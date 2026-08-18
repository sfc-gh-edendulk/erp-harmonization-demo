-- ============================================================================
-- Alpine Flavors: Semantic View + Cortex Search + Cortex Agent
-- ============================================================================
-- Enables natural language queries (in French) over the harmonized data.
--
-- IMPORTANT SYNTAX NOTE:
--   In FACTS / DIMENSIONS / METRICS the format is:
--       table_alias.NEW_SEMANTIC_NAME AS <real column or expression>
--   The LEFT side is the name you invent for the semantic layer.
--   The RIGHT side is the actual physical column. This is the reverse of
--   normal SQL aliasing and is easy to get backwards.
--
-- Three-act demo arc:
--   WHAT: "Quelles formulations sont menacees par la hausse de la vanille ?"
--   WHY:  "Quel fournisseur est le plus expose ?"
--   HOW:  "Propose des alternatives et redige un brief achats"
-- ============================================================================

USE WAREHOUSE COMPUTE_WH;
USE DATABASE ALPINE_ICED;
USE SCHEMA FLAVORS_CONSUMPTION;

-- ============================================================================
-- SEMANTIC VIEW
-- ============================================================================

CREATE OR REPLACE SEMANTIC VIEW SV_FLAVORS_ANALYTICS
-- Cinq entites. Noter la granularite : stock est au grain ingredient (pas
-- entrepot), sinon il serait plus fin que risque et le join stock_to_risque
-- serait refuse par le moteur.
    tables (
        FORMULATION as ALPINE_ICED.FLAVORS_CONSUMPTION.DT_FORMULATION_RISQUE primary key (FORMULATION_ID) comment='Formulations actives avec exposition au risque supply chain',
        RISQUE as ALPINE_ICED.FLAVORS_CONSUMPTION.DT_RISQUE_SUPPLY_CHAIN primary key (INGREDIENT_ID) comment='Score de risque fournisseur et volatilite prix par matiere premiere',
        STOCK as ALPINE_ICED.FLAVORS_CONSUMPTION.DT_ROTATION_STOCK primary key (INGREDIENT_ID) comment='Niveaux de stock consolides, couverture en mois, rotation et peremption par matiere premiere',
        PRODUCTION as ALPINE_ICED.FLAVORS_INTEGRATION.FACT_PRODUCTION primary key (PRODUCTION_ID) comment='Ordres de production',
        CLIENT as ALPINE_ICED.FLAVORS_INTEGRATION.DIM_CLIENT primary key (CLIENT_ID) comment='Clients de la division Flavors'
    )
    relationships (
        STOCK_TO_RISQUE as STOCK(INGREDIENT_ID) references RISQUE(INGREDIENT_ID),
        PRODUCTION_TO_FORMULATION as PRODUCTION(FORMULATION_ID) references FORMULATION(FORMULATION_ID)
    )
    facts (
        FORMULATION.SCORE_RISQUE_MAX as risque_max_ingredient comment='Score de risque le plus eleve parmi les ingredients de la formulation',
        FORMULATION.CHIFFRE_AFFAIRES as ca_12_mois_eur comment='Chiffre affaires sur 12 mois',
        RISQUE.SCORE_RISQUE_INGREDIENT as score_risque comment='Score de risque fournisseur 0-100',
        RISQUE.VARIATION_PRIX as variation_prix_3m_pct comment='Variation du prix marche sur 3 mois en pourcentage',
        RISQUE.VOLATILITE as indice_volatilite comment='Indice de volatilite du prix marche',
        RISQUE.DELAI_FOURNISSEUR as delai_moyen_jours comment='Delai de livraison moyen du fournisseur en jours',
        RISQUE.FIABILITE as note_fiabilite comment='Note de fiabilite du fournisseur sur 10',
        STOCK.QUANTITE_EN_STOCK_KG as stock_total_kg comment='Quantite totale en stock tous entrepots confondus, en kg',
        STOCK.VALEUR_DU_STOCK as valeur_totale_eur comment='Valeur du stock en euros',
        STOCK.COUVERTURE as couverture_mois comment='Nombre de mois de consommation couverts par le stock. Inferieur a 1 = rupture imminente, entre 1 et 2 = stock bas.',
        STOCK.CONSOMMATION_MENSUELLE_KG as conso_moyenne_mois_kg comment='Consommation mensuelle moyenne en kg, calculee sur les sorties de production',
        STOCK.JOURS_AVANT_PEREMPTION as jours_peremption_min comment='Nombre de jours avant peremption du lot le plus ancien',
        STOCK.NOMBRE_DE_LOTS as nb_lots comment='Nombre de lots en stock',
        STOCK.LOTS_PERIMES as nb_lots_perimes comment='Nombre de lots deja perimes',
        STOCK.LOTS_CRITIQUES as nb_lots_critiques comment='Nombre de lots a moins de 30 jours de la peremption',
        STOCK.NOMBRE_ENTREPOTS as nb_entrepots comment='Nombre d entrepots ou la matiere est stockee',
        PRODUCTION.QUANTITE as quantite_kg comment='Quantite produite en kg',
        PRODUCTION.RENDEMENT as rendement_pct comment='Rendement de production en pourcentage'
    )
    dimensions (
        FORMULATION.NOM_FORMULATION as formulation_nom comment='Nom de la formulation',
        FORMULATION.TYPE_DE_PRODUIT as type_produit comment='Type: CARAMEL, AROME, FOURRAGE, NAPPAGE',
        FORMULATION.CLIENT_DE_LA_FORMULATION as client_cible comment='Client cible de la formulation',
        FORMULATION.NIVEAU_DE_RISQUE as niveau_risque_global comment='CRITIQUE, ELEVE, MOYEN ou FAIBLE',
        FORMULATION.INGREDIENTS_MENACES as ingredients_a_risque comment='Liste des ingredients avec score de risque superieur a 50',
        RISQUE.NOM_INGREDIENT as ingredient_nom comment='Nom de la matiere premiere',
        RISQUE.FAMILLE_INGREDIENT as famille comment='Famille: VANILLE, CACAO, SUCRE, LAITIER, FRUIT, AGRUME, EPICE',
        RISQUE.ORIGINE_INGREDIENT as origine comment='Pays d origine de la matiere premiere',
        RISQUE.NOM_FOURNISSEUR as fournisseur_nom comment='Raison sociale du fournisseur',
        RISQUE.PAYS_DU_FOURNISSEUR as fournisseur_pays comment='Pays du fournisseur',
        RISQUE.NIVEAU_RISQUE_FOURNISSEUR as risque_fournisseur comment='Classification du risque fournisseur',
        STOCK.INGREDIENT_EN_STOCK as nom_ingredient comment='Nom de la matiere premiere en stock',
        STOCK.FAMILLE_EN_STOCK as famille comment='Famille de la matiere premiere en stock',
        STOCK.ENTREPOTS as entrepots comment='Liste des entrepots de stockage',
        STOCK.STATUT_DE_ROTATION as statut_rotation comment='RUPTURE_IMMINENTE (moins d un mois de couverture), STOCK_BAS (moins de deux mois), NORMAL, SURSTOCK (plus de six mois), DORMANT (aucune consommation enregistree)',
        PRODUCTION.DATE_DE_PRODUCTION as date_debut comment='Date de debut de production',
        PRODUCTION.STATUT_DE_PRODUCTION as statut comment='Statut de l ordre de production',
        PRODUCTION.LIGNE as ligne_production comment='Ligne de production utilisee',
        CLIENT.NOM_CLIENT as raison_sociale comment='Raison sociale du client',
        CLIENT.SEGMENT_CLIENT as segment comment='Segment industriel du client',
        CLIENT.PAYS_CLIENT as pays comment='Pays du client'
    )
    metrics (
        RISQUE.RISQUE_MOYEN as AVG(risque.score_risque_ingredient) comment='Score de risque moyen',
        RISQUE.RISQUE_MAXIMUM as MAX(risque.score_risque_ingredient) comment='Score de risque maximum',
        RISQUE.NB_INGREDIENTS_CRITIQUES as COUNT(CASE WHEN risque.score_risque_ingredient > 50 THEN 1 END) comment='Nombre d ingredients avec un score de risque superieur a 50',
        STOCK.VALEUR_STOCK_TOTALE as SUM(stock.valeur_du_stock) comment='Valeur totale du stock en euros',
        STOCK.COUVERTURE_MINIMALE as MIN(stock.couverture) comment='Couverture la plus faible en mois',
        STOCK.COUVERTURE_MOYENNE as AVG(stock.couverture) comment='Couverture moyenne en mois',
        STOCK.NB_INGREDIENTS_EN_STOCK as COUNT(stock.ingredient_id) comment='Nombre de matieres premieres en stock',
        PRODUCTION.PRODUCTION_TOTALE_KG as SUM(production.quantite) comment='Volume total produit en kg',
        PRODUCTION.RENDEMENT_MOYEN as AVG(production.rendement) comment='Rendement moyen de production',
        PRODUCTION.NB_ORDRES as COUNT(production.production_id) comment='Nombre d ordres de production',
        FORMULATION.CA_TOTAL as SUM(formulation.chiffre_affaires) comment='Chiffre affaires total sur 12 mois'
    )
    comment='Vue semantique Alpine Flavors : formulations, risques supply chain, niveaux et rotation des stocks, production. Requetes en langage naturel en francais.';

-- Verify it works
SELECT * FROM SEMANTIC_VIEW(
    SV_FLAVORS_ANALYTICS
    DIMENSIONS risque.nom_ingredient, risque.nom_fournisseur
    METRICS risque.risque_moyen
)
ORDER BY risque_moyen DESC
LIMIT 5;

-- ============================================================================
-- CORTEX SEARCH SERVICE: Formulation documentation
-- ============================================================================
USE SCHEMA ALPINE_ICED.FLAVORS_AGENTS;

CREATE OR REPLACE TABLE FORMULATION_DOCS AS
SELECT
    f.cd_form AS formulation_id,
    f.nom_formule AS titre,
    f.type_prod || CASE WHEN f.sous_type IS NOT NULL THEN ' - ' || f.sous_type ELSE '' END AS categorie,
    f.client_cible,
    f.responsable_rd,
    f.statut,
    COALESCE(f.notes, '') AS description,
    -- Composition as searchable text
    COALESCE((
        SELECT LISTAGG(
            i.libelle || ' (' || c.role_fonctionnel || ', ' || c.pct_nominal || '%' ||
            CASE WHEN c.substituable THEN ', substituable' ELSE '' END || ')', '; '
        ) WITHIN GROUP (ORDER BY c.ordre_ajout)
        FROM ALPINE_ICED.RAW_MARIADB.COMPOSITION c
        LEFT JOIN ALPINE_ICED.RAW_SQLSERVER.INGREDIENT i ON c.cd_ing = i.code_ingredient
        WHERE c.cd_form = f.cd_form
    ), '') AS composition_detail,
    -- Lab results as searchable text
    COALESCE((
        SELECT LISTAGG(
            r.type_test || ' (' || r.dt_test::STRING || '): note ' || r.score_sensoriel::STRING ||
            CASE WHEN r.notes_degustation IS NOT NULL THEN ' - ' || r.notes_degustation ELSE '' END, ' | '
        ) WITHIN GROUP (ORDER BY r.dt_test DESC)
        FROM ALPINE_ICED.RAW_MARIADB.RESULTAT_LABO r
        WHERE r.cd_form = f.cd_form AND r.validee = TRUE
    ), '') AS resultats_labo,
    -- Concatenated field for the search index
    f.nom_formule || ' | ' || f.type_prod || ' | ' || COALESCE(f.sous_type, '') || ' | ' ||
    COALESCE(f.client_cible, '') || ' | ' || COALESCE(f.notes, '') || ' | ' ||
    COALESCE(f.responsable_rd, '') AS texte_recherche
FROM ALPINE_ICED.RAW_MARIADB.FORMULE f;

CREATE OR REPLACE CORTEX SEARCH SERVICE CSS_FORMULATION_DOCS
    ON texte_recherche
    ATTRIBUTES titre, categorie, client_cible, statut
    WAREHOUSE = COMPUTE_WH
    TARGET_LAG = '1 hour'
    COMMENT = 'Recherche dans la documentation des formulations Alpine Flavors'
AS (
    SELECT
        formulation_id, titre, categorie, client_cible, statut,
        description, composition_detail, resultats_labo, texte_recherche
    FROM ALPINE_ICED.FLAVORS_AGENTS.FORMULATION_DOCS
);
-- ============================================================================
-- AGENT
-- ============================================================================
-- L'agent est deploye separement : voir 06_flavors_agent.sql
-- Il consomme les deux objets crees ci-dessus :
--   - la vue semantique SV_FLAVORS_ANALYTICS (outil Cortex Analyst)
--   - le service CSS_FORMULATION_DOCS (outil Cortex Search)
