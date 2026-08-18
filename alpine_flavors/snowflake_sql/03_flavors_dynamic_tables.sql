-- ============================================================================
-- Alpine Flavors: Dynamic Tables (Integration + Consumption Layers)
-- ============================================================================
-- Zero-orchestration harmonization of three source systems.
-- Dynamic Tables auto-refresh when source data changes.
-- This is the "Consolider" act of the demo.
-- ============================================================================

USE ROLE ALPINE_ICED_ROLE;
USE WAREHOUSE ALPINE_ICED_WH;
USE DATABASE ALPINE_ICED;

-- ============================================================================
-- INTEGRATION LAYER: Dimensions
-- ============================================================================
USE SCHEMA FLAVORS_INTEGRATION;

-- DIM_INGREDIENT: Unified ingredient master from SQL Server + MariaDB
CREATE OR REPLACE DYNAMIC TABLE DIM_INGREDIENT
    TARGET_LAG = '1 hour'
    WAREHOUSE = ALPINE_ICED_WH
AS
SELECT
    s.code_ingredient AS ingredient_id,
    s.libelle AS nom,
    s.famille,
    s.sous_famille,
    s.origine_geo AS origine,
    s.fournisseur_code AS supplier_id,
    s.unite_mesure,
    s.prix_unitaire_eur AS prix_catalogue,
    s.duree_vie_jours,
    s.temp_stockage,
    s.certification,
    s.allergene AS est_allergene,
    s.actif AS est_actif,
    -- Enrichment from MariaDB specs (when available)
    spec.fam_ing AS famille_rd,
    spec.certif AS certification_rd,
    spec.allergene AS type_allergene,
    spec.conditions_stockage AS conditions_detail,
    -- Computed: number of active formulations using this ingredient
    COALESCE(usage_stats.nb_formulations, 0) AS nb_formulations_actives,
    -- Computed: average consumption per month (kg)
    COALESCE(usage_stats.conso_moyenne_mois_kg, 0) AS conso_moyenne_mois_kg
FROM RAW_SQLSERVER.INGREDIENT s
LEFT JOIN RAW_MARIADB.INGREDIENT_SPEC spec
    ON s.code_ingredient = spec.cd_ing
LEFT JOIN (
    SELECT
        c.cd_ing,
        COUNT(DISTINCT c.cd_form) AS nb_formulations,
        COUNT(DISTINCT CASE WHEN f.statut = 'ACTIVE' THEN c.cd_form END) AS nb_formulations_actives,
        -- Rough consumption estimate from stock movements
        AVG(ABS(sm.quantite_kg)) AS conso_moyenne_mois_kg
    FROM RAW_MARIADB.COMPOSITION c
    JOIN RAW_MARIADB.FORMULE f ON c.cd_form = f.cd_form
    LEFT JOIN RAW_SQLSERVER.STOCK_MOUVEMENT sm
        ON sm.code_ingredient = c.cd_ing
        AND sm.type_mouvement = 'SORTIE_PRODUCTION'
        AND sm.date_mouvement >= DATEADD('month', -3, CURRENT_TIMESTAMP())
    GROUP BY c.cd_ing
) usage_stats ON s.code_ingredient = usage_stats.cd_ing;

-- DIM_FOURNISSEUR: Unified supplier dimension
CREATE OR REPLACE DYNAMIC TABLE DIM_FOURNISSEUR
    TARGET_LAG = '1 hour'
    WAREHOUSE = ALPINE_ICED_WH
AS
SELECT
    f.code_fournisseur AS supplier_id,
    f.raison_sociale AS nom,
    f.pays,
    f.ville,
    f.region,
    f.delai_livraison_j AS delai_moyen_jours,
    f.note_fiabilite,
    f.categorie,
    f.contact_nom,
    f.contact_email,
    f.actif AS est_actif,
    -- Computed: number of ingredients supplied
    COALESCE(ing_count.nb_ingredients, 0) AS nb_ingredients_fournis,
    -- Risk indicator based on reliability + distance
    CASE
        WHEN f.note_fiabilite < 6.0 THEN 'CRITIQUE'
        WHEN f.note_fiabilite < 7.5 OR f.delai_livraison_j > 30 THEN 'ELEVE'
        WHEN f.note_fiabilite < 8.5 OR f.delai_livraison_j > 15 THEN 'MOYEN'
        ELSE 'FAIBLE'
    END AS niveau_risque
FROM RAW_SQLSERVER.FOURNISSEUR f
LEFT JOIN (
    SELECT fournisseur_code, COUNT(*) AS nb_ingredients
    FROM RAW_SQLSERVER.INGREDIENT
    WHERE actif = TRUE
    GROUP BY fournisseur_code
) ing_count ON f.code_fournisseur = ing_count.fournisseur_code;

-- DIM_FORMULATION: Recipe dimension with risk exposure
CREATE OR REPLACE DYNAMIC TABLE DIM_FORMULATION
    TARGET_LAG = '1 hour'
    WAREHOUSE = ALPINE_ICED_WH
AS
SELECT
    f.cd_form AS formulation_id,
    f.nom_formule AS nom,
    f.type_prod AS type_produit,
    f.sous_type,
    f.version,
    f.dt_creation AS date_creation,
    f.dt_modification AS date_modification,
    f.statut,
    f.client_cible,
    f.responsable_rd,
    f.score_innovation,
    f.notes,
    -- Composition stats
    COALESCE(comp.nb_ingredients, 0) AS nb_ingredients,
    COALESCE(comp.nb_substituables, 0) AS nb_ingredients_substituables,
    -- Risk: count of high-volatility ingredients
    COALESCE(comp.nb_ingredients_volatils, 0) AS nb_ingredients_volatils,
    -- Latest lab score
    lab.dernier_score_sensoriel,
    lab.derniere_conformite
FROM RAW_MARIADB.FORMULE f
LEFT JOIN (
    SELECT
        c.cd_form,
        COUNT(*) AS nb_ingredients,
        SUM(CASE WHEN c.substituable THEN 1 ELSE 0 END) AS nb_substituables,
        SUM(CASE WHEN i.famille IN ('VANILLE', 'FRUIT', 'AGRUME', 'EPICE') THEN 1 ELSE 0 END) AS nb_ingredients_volatils
    FROM RAW_MARIADB.COMPOSITION c
    LEFT JOIN RAW_SQLSERVER.INGREDIENT i ON c.cd_ing = i.code_ingredient
    GROUP BY c.cd_form
) comp ON f.cd_form = comp.cd_form
LEFT JOIN (
    SELECT
        cd_form,
        FIRST_VALUE(score_sensoriel) OVER (PARTITION BY cd_form ORDER BY dt_test DESC) AS dernier_score_sensoriel,
        FIRST_VALUE(conformite_regl) OVER (PARTITION BY cd_form ORDER BY dt_test DESC) AS derniere_conformite
    FROM RAW_MARIADB.RESULTAT_LABO
    WHERE validee = TRUE
    QUALIFY ROW_NUMBER() OVER (PARTITION BY cd_form ORDER BY dt_test DESC) = 1
) lab ON f.cd_form = lab.cd_form;

-- DIM_CLIENT: Flatten JSON clients
CREATE OR REPLACE DYNAMIC TABLE DIM_CLIENT
    TARGET_LAG = '1 hour'
    WAREHOUSE = ALPINE_ICED_WH
AS
SELECT
    raw_json:clientId::STRING AS client_id,
    raw_json:raisonSociale::STRING AS raison_sociale,
    raw_json:pays::STRING AS pays,
    raw_json:ville::STRING AS ville,
    raw_json:segment::STRING AS segment,
    raw_json:contactPrincipal.nom::STRING AS contact_nom,
    raw_json:contactPrincipal.prenom::STRING AS contact_prenom,
    raw_json:contactPrincipal.email::STRING AS contact_email,
    raw_json:ca_annuel_eur::NUMBER(18,2) AS ca_annuel_eur,
    raw_json:actif::BOOLEAN AS est_actif
FROM RAW_ERP_JSON.CLIENT;

-- ============================================================================
-- INTEGRATION LAYER: Facts
-- ============================================================================

-- FACT_PRODUCTION: Production runs
CREATE OR REPLACE DYNAMIC TABLE FACT_PRODUCTION
    TARGET_LAG = '1 hour'
    WAREHOUSE = ALPINE_ICED_WH
AS
SELECT
    op.id_ordre AS production_id,
    op.code_formule AS formulation_id,
    op.date_debut,
    op.date_fin,
    op.quantite_kg,
    op.machine_id,
    op.ligne_production,
    op.operateur,
    op.statut,
    op.rendement_pct,
    op.lot_sortie,
    -- Derived
    DATEDIFF('hour', op.date_debut, op.date_fin) AS duree_heures,
    op.quantite_kg / NULLIF(DATEDIFF('hour', op.date_debut, op.date_fin), 0) AS debit_kg_h,
    -- Link to formulation type
    f.type_prod AS type_produit,
    f.client_cible
FROM RAW_SQLSERVER.ORDRE_PRODUCTION op
LEFT JOIN RAW_MARIADB.FORMULE f ON op.code_formule = f.cd_form;

-- FACT_COMMANDES: Flatten JSON orders
CREATE OR REPLACE DYNAMIC TABLE FACT_COMMANDES
    TARGET_LAG = '1 hour'
    WAREHOUSE = ALPINE_ICED_WH
AS
SELECT
    cmd.raw_json:commandeId::STRING AS commande_id,
    cmd.raw_json:clientId::STRING AS client_id,
    cmd.raw_json:dateCommande::DATE AS date_commande,
    cmd.raw_json:dateLivraisonSouhaitee::DATE AS date_livraison_souhaitee,
    cmd.raw_json:statut::STRING AS statut,
    cmd.raw_json:commercial::STRING AS commercial,
    cmd.raw_json:montantTotalEur::NUMBER(18,2) AS montant_total_eur,
    -- Flatten line items
    line.value:formuleRef::STRING AS formulation_id,
    line.value:quantiteKg::NUMBER(18,2) AS quantite_kg,
    line.value:prixUnitaireEur::NUMBER(18,2) AS prix_unitaire_eur,
    line.value:quantiteKg::NUMBER * line.value:prixUnitaireEur::NUMBER AS montant_ligne_eur
FROM RAW_ERP_JSON.COMMANDE_CLIENT cmd,
    LATERAL FLATTEN(input => cmd.raw_json:lignes) line;

-- FACT_INVENTAIRE: Current stock with derived metrics
CREATE OR REPLACE DYNAMIC TABLE FACT_INVENTAIRE
    TARGET_LAG = '1 hour'
    WAREHOUSE = ALPINE_ICED_WH
AS
SELECT
    inv.code_ingredient AS ingredient_id,
    inv.entrepot,
    inv.lot,
    inv.quantite_disponible AS stock_kg,
    inv.date_peremption,
    inv.date_derniere_maj,
    inv.zone_stockage,
    -- Days until expiry
    DATEDIFF('day', CURRENT_DATE(), inv.date_peremption) AS jours_avant_peremption,
    -- Risk flags
    CASE
        WHEN inv.date_peremption < CURRENT_DATE() THEN 'PERIME'
        WHEN DATEDIFF('day', CURRENT_DATE(), inv.date_peremption) < 30 THEN 'CRITIQUE'
        WHEN DATEDIFF('day', CURRENT_DATE(), inv.date_peremption) < 90 THEN 'ATTENTION'
        ELSE 'OK'
    END AS statut_peremption,
    -- Ingredient context
    i.libelle AS nom_ingredient,
    i.famille,
    i.prix_unitaire_eur,
    inv.quantite_disponible * i.prix_unitaire_eur AS valeur_stock_eur
FROM RAW_SQLSERVER.INVENTAIRE inv
JOIN RAW_SQLSERVER.INGREDIENT i ON inv.code_ingredient = i.code_ingredient;

-- ============================================================================
-- CONSUMPTION LAYER: Aggregated analytics views
-- ============================================================================
USE SCHEMA FLAVORS_CONSUMPTION;

-- Supply chain risk per ingredient (the heart of "Anticiper")
CREATE OR REPLACE DYNAMIC TABLE DT_RISQUE_SUPPLY_CHAIN
    TARGET_LAG = '1 hour'
    WAREHOUSE = ALPINE_ICED_WH
AS
SELECT
    i.ingredient_id,
    i.nom AS ingredient_nom,
    i.famille,
    i.origine,
    i.supplier_id,
    f.nom AS fournisseur_nom,
    f.pays AS fournisseur_pays,
    f.delai_moyen_jours,
    f.note_fiabilite,
    f.niveau_risque AS risque_fournisseur,
    -- Price trend (latest vs 3 months ago)
    latest_price.prix_marche_eur_kg AS prix_actuel,
    prev_price.prix_marche_eur_kg AS prix_3_mois,
    CASE
        WHEN prev_price.prix_marche_eur_kg > 0
        THEN ROUND((latest_price.prix_marche_eur_kg - prev_price.prix_marche_eur_kg)
              / prev_price.prix_marche_eur_kg * 100, 1)
        ELSE 0
    END AS variation_prix_3m_pct,
    -- Volatility
    COALESCE(latest_price.indice_volatilite, 0) AS indice_volatilite,
    -- Stock coverage
    inv_agg.stock_total_kg,
    i.conso_moyenne_mois_kg,
    CASE
        WHEN i.conso_moyenne_mois_kg > 0
        THEN ROUND(inv_agg.stock_total_kg / i.conso_moyenne_mois_kg, 1)
        ELSE 999
    END AS couverture_mois,
    -- Formulation exposure
    i.nb_formulations_actives,
    -- Overall risk score (0-100)
    LEAST(100, GREATEST(0,
        (CASE WHEN f.note_fiabilite < 7 THEN 30 WHEN f.note_fiabilite < 8 THEN 15 ELSE 0 END)
        + (CASE WHEN f.delai_moyen_jours > 30 THEN 20 WHEN f.delai_moyen_jours > 15 THEN 10 ELSE 0 END)
        + (CASE WHEN COALESCE(latest_price.indice_volatilite, 0) > 7 THEN 25
                WHEN COALESCE(latest_price.indice_volatilite, 0) > 4 THEN 12 ELSE 0 END)
        + (CASE WHEN i.nb_formulations_actives > 10 THEN 15
                WHEN i.nb_formulations_actives > 5 THEN 8 ELSE 0 END)
        + (CASE WHEN COALESCE(inv_agg.stock_total_kg / NULLIF(i.conso_moyenne_mois_kg, 0), 999) < 1 THEN 20
                WHEN COALESCE(inv_agg.stock_total_kg / NULLIF(i.conso_moyenne_mois_kg, 0), 999) < 2 THEN 10 ELSE 0 END)
    )) AS score_risque
FROM FLAVORS_INTEGRATION.DIM_INGREDIENT i
LEFT JOIN FLAVORS_INTEGRATION.DIM_FOURNISSEUR f ON i.supplier_id = f.supplier_id
LEFT JOIN (
    SELECT cd_ing, prix_marche_eur_kg, indice_volatilite
    FROM RAW_MARIADB.PRIX_MARCHE
    QUALIFY ROW_NUMBER() OVER (PARTITION BY cd_ing ORDER BY mois DESC) = 1
) latest_price ON i.ingredient_id = latest_price.cd_ing
LEFT JOIN (
    SELECT cd_ing, prix_marche_eur_kg
    FROM RAW_MARIADB.PRIX_MARCHE
    WHERE mois <= DATEADD('month', -3, CURRENT_DATE())
    QUALIFY ROW_NUMBER() OVER (PARTITION BY cd_ing ORDER BY mois DESC) = 1
) prev_price ON i.ingredient_id = prev_price.cd_ing
LEFT JOIN (
    SELECT ingredient_id, SUM(stock_kg) AS stock_total_kg
    FROM FLAVORS_INTEGRATION.FACT_INVENTAIRE
    WHERE statut_peremption != 'PERIME'
    GROUP BY ingredient_id
) inv_agg ON i.ingredient_id = inv_agg.ingredient_id;

-- Formulation risk exposure (which recipes are threatened)
CREATE OR REPLACE DYNAMIC TABLE DT_FORMULATION_RISQUE
    TARGET_LAG = '1 hour'
    WAREHOUSE = ALPINE_ICED_WH
AS
SELECT
    df.formulation_id,
    df.nom AS formulation_nom,
    df.type_produit,
    df.client_cible,
    df.statut,
    df.nb_ingredients,
    df.nb_ingredients_volatils,
    df.dernier_score_sensoriel,
    -- Max risk from any ingredient in this formulation
    MAX(risk.score_risque) AS risque_max_ingredient,
    -- Average risk across all ingredients
    AVG(risk.score_risque) AS risque_moyen,
    -- Ingredients at risk (score > 50)
    LISTAGG(
        CASE WHEN risk.score_risque > 50 THEN risk.ingredient_nom END, ', '
    ) WITHIN GROUP (ORDER BY risk.score_risque DESC) AS ingredients_a_risque,
    -- Revenue exposure (total order value for this formulation)
    COALESCE(rev.ca_12m, 0) AS ca_12_mois_eur,
    -- Combined risk rating
    CASE
        WHEN MAX(risk.score_risque) > 70 THEN 'CRITIQUE'
        WHEN MAX(risk.score_risque) > 50 THEN 'ELEVE'
        WHEN MAX(risk.score_risque) > 30 THEN 'MOYEN'
        ELSE 'FAIBLE'
    END AS niveau_risque_global
FROM FLAVORS_INTEGRATION.DIM_FORMULATION df
JOIN RAW_MARIADB.COMPOSITION c ON df.formulation_id = c.cd_form
LEFT JOIN FLAVORS_CONSUMPTION.DT_RISQUE_SUPPLY_CHAIN risk ON c.cd_ing = risk.ingredient_id
LEFT JOIN (
    SELECT formulation_id, SUM(montant_ligne_eur) AS ca_12m
    FROM FLAVORS_INTEGRATION.FACT_COMMANDES
    WHERE date_commande >= DATEADD('month', -12, CURRENT_DATE())
    GROUP BY formulation_id
) rev ON df.formulation_id = rev.formulation_id
WHERE df.statut = 'ACTIVE'
GROUP BY df.formulation_id, df.nom, df.type_produit, df.client_cible, df.statut,
         df.nb_ingredients, df.nb_ingredients_volatils, df.dernier_score_sensoriel, rev.ca_12m;

-- Stock rotation analysis
-- GRAIN: one row per ingredient (NOT per warehouse). Coverage must be computed
-- from consolidated stock across all warehouses, otherwise it is understated by
-- the number of warehouses. Keeping entrepot in the grain also made this table
-- finer than DT_RISQUE_SUPPLY_CHAIN, which blocked joins in the semantic view.
-- Warehouse and lot level detail lives in FACT_INVENTAIRE.
CREATE OR REPLACE DYNAMIC TABLE DT_ROTATION_STOCK
    TARGET_LAG = '1 hour'
    WAREHOUSE = COMPUTE_WH
AS
SELECT
    inv.ingredient_id,
    inv.nom_ingredient,
    inv.famille,
    SUM(inv.stock_kg) AS stock_total_kg,
    SUM(inv.valeur_stock_eur) AS valeur_totale_eur,
    COUNT(DISTINCT inv.entrepot) AS nb_entrepots,
    LISTAGG(DISTINCT inv.entrepot, ', ') WITHIN GROUP (ORDER BY inv.entrepot) AS entrepots,
    COUNT(*) AS nb_lots,
    MIN(inv.jours_avant_peremption) AS jours_peremption_min,
    COUNT(CASE WHEN inv.statut_peremption = 'PERIME' THEN 1 END) AS nb_lots_perimes,
    COUNT(CASE WHEN inv.statut_peremption = 'CRITIQUE' THEN 1 END) AS nb_lots_critiques,
    di.conso_moyenne_mois_kg,
    CASE WHEN di.conso_moyenne_mois_kg > 0
         THEN ROUND(SUM(inv.stock_kg) / di.conso_moyenne_mois_kg, 1)
         ELSE NULL END AS couverture_mois,
    CASE
        WHEN di.conso_moyenne_mois_kg IS NULL OR di.conso_moyenne_mois_kg <= 0 THEN 'DORMANT'
        WHEN SUM(inv.stock_kg) / di.conso_moyenne_mois_kg > 6 THEN 'SURSTOCK'
        WHEN SUM(inv.stock_kg) / di.conso_moyenne_mois_kg < 1 THEN 'RUPTURE_IMMINENTE'
        WHEN SUM(inv.stock_kg) / di.conso_moyenne_mois_kg < 2 THEN 'STOCK_BAS'
        ELSE 'NORMAL'
    END AS statut_rotation
FROM ALPINE_ICED.FLAVORS_INTEGRATION.FACT_INVENTAIRE inv
JOIN ALPINE_ICED.FLAVORS_INTEGRATION.DIM_INGREDIENT di
    ON inv.ingredient_id = di.ingredient_id
GROUP BY inv.ingredient_id, inv.nom_ingredient, inv.famille, di.conso_moyenne_mois_kg;

-- KPI overview (for dashboard)
CREATE OR REPLACE DYNAMIC TABLE DT_KPI_OVERVIEW
    TARGET_LAG = '1 hour'
    WAREHOUSE = ALPINE_ICED_WH
AS
SELECT
    -- Formulations
    (SELECT COUNT(*) FROM FLAVORS_INTEGRATION.DIM_FORMULATION WHERE statut = 'ACTIVE') AS formulations_actives,
    (SELECT COUNT(*) FROM FLAVORS_INTEGRATION.DIM_FORMULATION WHERE statut = 'EN_TEST') AS formulations_en_test,
    -- Supply chain
    (SELECT COUNT(*) FROM DT_RISQUE_SUPPLY_CHAIN WHERE score_risque > 50) AS ingredients_a_risque,
    (SELECT ROUND(AVG(score_risque), 1) FROM DT_RISQUE_SUPPLY_CHAIN) AS score_risque_moyen,
    -- Stock
    (SELECT ROUND(SUM(valeur_totale_eur), 0) FROM DT_ROTATION_STOCK) AS valeur_stock_total_eur,
    (SELECT COUNT(*) FROM DT_ROTATION_STOCK WHERE statut_rotation = 'RUPTURE_IMMINENTE') AS ingredients_rupture_imminente,
    (SELECT COUNT(*) FROM DT_ROTATION_STOCK WHERE statut_rotation = 'SURSTOCK') AS ingredients_surstock,
    -- Commercial
    (SELECT ROUND(SUM(montant_ligne_eur), 0) FROM FLAVORS_INTEGRATION.FACT_COMMANDES WHERE date_commande >= DATEADD('month', -12, CURRENT_DATE())) AS ca_12_mois_eur,
    (SELECT COUNT(DISTINCT client_id) FROM FLAVORS_INTEGRATION.FACT_COMMANDES WHERE date_commande >= DATEADD('month', -3, CURRENT_DATE())) AS clients_actifs_3m,
    -- Production
    (SELECT ROUND(AVG(rendement_pct), 1) FROM FLAVORS_INTEGRATION.FACT_PRODUCTION WHERE statut = 'TERMINE' AND date_debut >= DATEADD('month', -3, CURRENT_DATE())) AS rendement_moyen_3m;
