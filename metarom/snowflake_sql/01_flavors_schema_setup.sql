-- ============================================================================
-- Alpine Flavors Division: Schema Setup
-- ============================================================================
-- Creates three source schemas mimicking Metarom's actual legacy stack:
--   RAW_SQLSERVER  -> Production (French snake_case)
--   RAW_MARIADB    -> R&D Formulations (abbreviated French, inconsistent)
--   RAW_ERP_JSON   -> Commercial ERP (JSON/VARIANT, camelCase)
-- ============================================================================

USE ROLE ALPINE_ICED_ROLE;
USE WAREHOUSE ALPINE_ICED_WH;
USE DATABASE ALPINE_ICED;

-- ============================================================================
-- SCHEMA 1: RAW_SQLSERVER (Production System)
-- ============================================================================
CREATE SCHEMA IF NOT EXISTS RAW_SQLSERVER
    COMMENT = 'Source: SQL Server on-prem - Production, inventory, machines';

USE SCHEMA RAW_SQLSERVER;

CREATE OR REPLACE TABLE INGREDIENT (
    code_ingredient     STRING NOT NULL,
    libelle             STRING,
    famille             STRING,
    sous_famille        STRING,
    origine_geo         STRING,
    fournisseur_code    STRING,
    unite_mesure        STRING DEFAULT 'KG',
    prix_unitaire_eur   NUMBER(18,4),
    duree_vie_jours     INT,
    temp_stockage       STRING,
    certification       STRING,
    allergene           BOOLEAN DEFAULT FALSE,
    actif               BOOLEAN DEFAULT TRUE,
    date_creation       DATE,
    CONSTRAINT PK_INGREDIENT PRIMARY KEY (code_ingredient)
);

CREATE OR REPLACE TABLE FOURNISSEUR (
    code_fournisseur    STRING NOT NULL,
    raison_sociale      STRING,
    pays                STRING,
    ville               STRING,
    region              STRING,
    delai_livraison_j   INT,
    note_fiabilite      NUMBER(3,1),
    categorie           STRING,
    contact_nom         STRING,
    contact_email       STRING,
    actif               BOOLEAN DEFAULT TRUE,
    date_creation       DATE,
    CONSTRAINT PK_FOURNISSEUR PRIMARY KEY (code_fournisseur)
);

CREATE OR REPLACE TABLE ORDRE_PRODUCTION (
    id_ordre            STRING NOT NULL,
    code_formule        STRING,
    date_debut          TIMESTAMP_NTZ,
    date_fin            TIMESTAMP_NTZ,
    quantite_kg         NUMBER(18,3),
    machine_id          STRING,
    ligne_production    STRING,
    operateur           STRING,
    statut              STRING DEFAULT 'TERMINE',
    rendement_pct       NUMBER(5,2),
    lot_sortie          STRING,
    commentaire         STRING,
    CONSTRAINT PK_ORDRE_PRODUCTION PRIMARY KEY (id_ordre)
);

CREATE OR REPLACE TABLE STOCK_MOUVEMENT (
    id_mouvement        STRING NOT NULL,
    code_ingredient     STRING,
    entrepot            STRING,
    quantite_kg         NUMBER(18,3),
    type_mouvement      STRING,
    date_mouvement      TIMESTAMP_NTZ,
    lot                 STRING,
    reference_ordre     STRING,
    operateur           STRING,
    CONSTRAINT PK_STOCK_MOUVEMENT PRIMARY KEY (id_mouvement)
);

CREATE OR REPLACE TABLE INVENTAIRE (
    code_ingredient     STRING NOT NULL,
    entrepot            STRING NOT NULL,
    lot                 STRING NOT NULL,
    quantite_disponible NUMBER(18,3),
    date_peremption     DATE,
    date_derniere_maj   TIMESTAMP_NTZ,
    zone_stockage       STRING,
    CONSTRAINT PK_INVENTAIRE PRIMARY KEY (code_ingredient, entrepot, lot)
);

CREATE OR REPLACE TABLE MACHINE_PROD (
    machine_id          STRING NOT NULL,
    description         STRING,
    ligne_production    STRING,
    type_machine        STRING,
    capacite_max_kg_h   NUMBER(18,2),
    date_installation   DATE,
    dernier_entretien   DATE,
    statut              STRING DEFAULT 'ACTIVE',
    CONSTRAINT PK_MACHINE_PROD PRIMARY KEY (machine_id)
);

-- ============================================================================
-- SCHEMA 2: RAW_MARIADB (R&D Formulations)
-- ============================================================================
CREATE SCHEMA IF NOT EXISTS RAW_MARIADB
    COMMENT = 'Source: MariaDB on-prem - R&D formulations, lab results, specs';

USE SCHEMA RAW_MARIADB;

CREATE OR REPLACE TABLE FORMULE (
    cd_form             STRING NOT NULL,
    nom_formule         STRING,
    type_prod           STRING,
    sous_type           STRING,
    version             INT DEFAULT 1,
    dt_creation         DATE,
    dt_modification     DATE,
    statut              STRING DEFAULT 'ACTIVE',
    client_cible        STRING,
    responsable_rd      STRING,
    notes               STRING,
    score_innovation    NUMBER(3,1),
    CONSTRAINT PK_FORMULE PRIMARY KEY (cd_form)
);

CREATE OR REPLACE TABLE COMPOSITION (
    cd_form             STRING NOT NULL,
    cd_ing              STRING NOT NULL,
    pct_min             NUMBER(8,4),
    pct_max             NUMBER(8,4),
    pct_nominal         NUMBER(8,4),
    role_fonctionnel    STRING,
    substituable        BOOLEAN DEFAULT FALSE,
    groupe_substitution STRING,
    ordre_ajout         INT,
    CONSTRAINT PK_COMPOSITION PRIMARY KEY (cd_form, cd_ing)
);

CREATE OR REPLACE TABLE INGREDIENT_SPEC (
    cd_ing              STRING NOT NULL,
    lib_ing             STRING,
    fam_ing             STRING,
    orig_geo            STRING,
    certif              STRING,
    allergene           STRING,
    duree_vie_j         INT,
    conditions_stockage STRING,
    fiche_technique_url STRING,
    CONSTRAINT PK_INGREDIENT_SPEC PRIMARY KEY (cd_ing)
);

CREATE OR REPLACE TABLE RESULTAT_LABO (
    id_test             STRING NOT NULL,
    cd_form             STRING,
    dt_test             DATE,
    type_test           STRING,
    score_sensoriel     NUMBER(5,2),
    conformite_regl     BOOLEAN,
    nutriscore          STRING,
    notes_degustation   STRING,
    technicien          STRING,
    validee             BOOLEAN DEFAULT FALSE,
    CONSTRAINT PK_RESULTAT_LABO PRIMARY KEY (id_test)
);

CREATE OR REPLACE TABLE PRIX_MARCHE (
    cd_ing              STRING NOT NULL,
    mois                DATE NOT NULL,
    prix_marche_eur_kg  NUMBER(18,4),
    variation_pct       NUMBER(8,2),
    indice_volatilite   NUMBER(5,2),
    source_donnee       STRING,
    CONSTRAINT PK_PRIX_MARCHE PRIMARY KEY (cd_ing, mois)
);

-- ============================================================================
-- SCHEMA 3: RAW_ERP_JSON (Commercial ERP - JSON API)
-- ============================================================================
CREATE SCHEMA IF NOT EXISTS RAW_ERP_JSON
    COMMENT = 'Source: Specialized ERP via JSON API - Orders, clients, invoices';

USE SCHEMA RAW_ERP_JSON;

CREATE OR REPLACE TABLE COMMANDE_CLIENT (
    raw_json            VARIANT NOT NULL,
    _loaded_at          TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE OR REPLACE TABLE CLIENT (
    raw_json            VARIANT NOT NULL,
    _loaded_at          TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE OR REPLACE TABLE FACTURE (
    raw_json            VARIANT NOT NULL,
    _loaded_at          TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- ============================================================================
-- Integration + Consumption schemas
-- ============================================================================
CREATE SCHEMA IF NOT EXISTS FLAVORS_INTEGRATION
    COMMENT = 'Harmonized layer for Alpine Flavors division';

CREATE SCHEMA IF NOT EXISTS FLAVORS_CONSUMPTION
    COMMENT = 'Consumption layer - KPIs, risk scores, analytics-ready';

CREATE SCHEMA IF NOT EXISTS FLAVORS_AGENTS
    COMMENT = 'Cortex Agent and search services for Flavors division';
