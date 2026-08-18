-- ============================================================================
-- Alpine Flavors: Semantic View + Cortex Agent
-- ============================================================================
-- Enables natural language queries over the harmonized data.
-- Three-act demo arc:
--   WHAT: "Quelles formulations sont menacees par la hausse de la vanille ?"
--   WHY:  "Quel fournisseur est le plus expose ?"
--   HOW:  "Propose des alternatives et envoie un brief achats"
-- ============================================================================

USE ROLE ALPINE_ICED_ROLE;
USE WAREHOUSE ALPINE_ICED_WH;
USE DATABASE ALPINE_ICED;
USE SCHEMA FLAVORS_CONSUMPTION;

-- ============================================================================
-- SEMANTIC VIEW: Formulation & Supply Chain Analytics
-- ============================================================================

CREATE OR REPLACE SEMANTIC VIEW SV_FLAVORS_ANALYTICS
TABLES (
    formulation AS ALPINE_ICED.FLAVORS_CONSUMPTION.DT_FORMULATION_RISQUE
        PRIMARY KEY (formulation_id),
    risque AS ALPINE_ICED.FLAVORS_CONSUMPTION.DT_RISQUE_SUPPLY_CHAIN
        PRIMARY KEY (ingredient_id),
    stock AS ALPINE_ICED.FLAVORS_CONSUMPTION.DT_ROTATION_STOCK
        PRIMARY KEY (ingredient_id, entrepot),
    production AS ALPINE_ICED.FLAVORS_INTEGRATION.FACT_PRODUCTION
        PRIMARY KEY (production_id),
    commandes AS ALPINE_ICED.FLAVORS_INTEGRATION.FACT_COMMANDES
        PRIMARY KEY (commande_id, formulation_id),
    client AS ALPINE_ICED.FLAVORS_INTEGRATION.DIM_CLIENT
        PRIMARY KEY (client_id)
)
RELATIONSHIPS (
    commandes_to_formulation AS commandes.formulation_id REFERENCES formulation.formulation_id,
    commandes_to_client AS commandes.client_id REFERENCES client.client_id,
    production_to_formulation AS production.formulation_id REFERENCES formulation.formulation_id
)
FACTS (
    formulation.risque_max_ingredient AS score_risque_max,
    formulation.risque_moyen AS score_risque_moyen,
    formulation.ca_12_mois_eur AS chiffre_affaires_12m,
    formulation.nb_ingredients AS nombre_ingredients,
    risque.score_risque AS score_risque_ingredient,
    risque.variation_prix_3m_pct AS variation_prix,
    risque.indice_volatilite AS volatilite,
    risque.delai_moyen_jours AS delai_fournisseur,
    risque.note_fiabilite AS fiabilite_fournisseur,
    stock.stock_total_kg AS stock_kg,
    stock.valeur_totale_eur AS valeur_stock,
    stock.couverture_mois AS couverture_stock_mois,
    production.quantite_kg AS production_kg,
    production.rendement_pct AS rendement_production,
    commandes.quantite_kg AS commande_kg,
    commandes.montant_ligne_eur AS montant_commande
)
DIMENSIONS (
    formulation.formulation_nom AS nom_formulation,
    formulation.type_produit AS type_produit,
    formulation.client_cible AS client_cible,
    formulation.statut AS statut_formulation,
    formulation.niveau_risque_global AS niveau_risque_formulation,
    formulation.ingredients_a_risque AS ingredients_menaces,
    risque.ingredient_nom AS nom_ingredient,
    risque.famille AS famille_ingredient,
    risque.origine AS origine_ingredient,
    risque.fournisseur_nom AS nom_fournisseur,
    risque.fournisseur_pays AS pays_fournisseur,
    risque.risque_fournisseur AS niveau_risque_fournisseur,
    stock.nom_ingredient AS ingredient_stock,
    stock.entrepot AS entrepot,
    stock.statut_rotation AS statut_rotation,
    production.date_debut AS date_production,
    production.formulation_id AS formulation_produite,
    production.statut AS statut_production,
    commandes.date_commande AS date_commande,
    commandes.statut AS statut_commande,
    client.raison_sociale AS nom_client,
    client.segment AS segment_client,
    client.pays AS pays_client
)
METRICS (
    formulation.total_ca AS SUM(chiffre_affaires_12m),
    formulation.nb_formulations_a_risque AS COUNT_IF(score_risque_max > 50),
    risque.moyenne_risque AS AVG(score_risque_ingredient),
    stock.valeur_stock_totale AS SUM(valeur_stock),
    production.production_totale_kg AS SUM(production_kg),
    production.rendement_moyen AS AVG(rendement_production),
    commandes.ca_total AS SUM(montant_commande),
    commandes.volume_total_kg AS SUM(commande_kg)
)
COMMENT = 'Vue semantique Alpine Flavors - analyse des formulations, risques supply chain, stocks et production. Permet les requetes en langage naturel sur les donnees harmonisees de la division aromes et caramels.';

-- ============================================================================
-- CORTEX SEARCH SERVICE: Formulation documentation
-- ============================================================================
USE SCHEMA FLAVORS_AGENTS;

-- Create a search-ready table combining formulation details + lab notes
CREATE OR REPLACE TABLE FORMULATION_DOCS AS
SELECT
    f.cd_form AS formulation_id,
    f.nom_formule AS titre,
    f.type_prod || ' - ' || COALESCE(f.sous_type, '') AS categorie,
    f.client_cible,
    f.responsable_rd,
    f.statut,
    f.notes AS description,
    -- Composition as text
    (SELECT LISTAGG(
        c2.cd_ing || ' (' || c2.role_fonctionnel || ', ' || c2.pct_nominal || '%' ||
        CASE WHEN c2.substituable THEN ', substituable' ELSE '' END || ')', '; '
     ) WITHIN GROUP (ORDER BY c2.ordre_ajout)
     FROM RAW_MARIADB.COMPOSITION c2
     WHERE c2.cd_form = f.cd_form
    ) AS composition_detail,
    -- Lab results as text
    (SELECT LISTAGG(
        r2.type_test || ' (' || r2.dt_test::STRING || '): ' || r2.score_sensoriel::STRING ||
        CASE WHEN r2.notes_degustation IS NOT NULL THEN ' - ' || r2.notes_degustation ELSE '' END, ' | '
     ) WITHIN GROUP (ORDER BY r2.dt_test DESC)
     FROM RAW_MARIADB.RESULTAT_LABO r2
     WHERE r2.cd_form = f.cd_form AND r2.validee = TRUE
    ) AS resultats_labo,
    -- Full searchable text
    f.nom_formule || ' ' || COALESCE(f.notes, '') || ' ' ||
    COALESCE(f.client_cible, '') || ' ' || f.type_prod || ' ' ||
    COALESCE(f.sous_type, '') AS texte_recherche
FROM RAW_MARIADB.FORMULE f;

-- Create Cortex Search service
CREATE OR REPLACE CORTEX SEARCH SERVICE CSS_FORMULATION_DOCS
    ON texte_recherche
    ATTRIBUTES titre, categorie, client_cible, statut
    WAREHOUSE = ALPINE_ICED_WH
    TARGET_LAG = '1 hour'
    COMMENT = 'Recherche dans la documentation des formulations Alpine Flavors'
AS (
    SELECT
        formulation_id,
        titre,
        categorie,
        client_cible,
        statut,
        description,
        composition_detail,
        resultats_labo,
        texte_recherche
    FROM FLAVORS_AGENTS.FORMULATION_DOCS
);

-- ============================================================================
-- CORTEX AGENT
-- ============================================================================

CREATE OR REPLACE CORTEX AGENT ALPINE_FLAVORS_AGENT
    COMMENT = 'Agent intelligence formulation et supply chain - Alpine Flavors'
    MODEL = 'claude-3-5-sonnet'
    TOOLS = (
        SEMANTIC_VIEW_TOOL(
            SEMANTIC_VIEW => 'ALPINE_ICED.FLAVORS_CONSUMPTION.SV_FLAVORS_ANALYTICS'
        ),
        CORTEX_SEARCH_TOOL(
            CORTEX_SEARCH_SERVICE => 'ALPINE_ICED.FLAVORS_AGENTS.CSS_FORMULATION_DOCS',
            MAX_RESULTS => 5,
            TITLE_COLUMN => 'titre',
            ID_COLUMN => 'formulation_id'
        )
    )
    SYSTEM_PROMPT = '
Tu es l''assistant intelligence formulation d''Alpine Flavors, la division aromes et caramels du groupe Alpine Iced Bakes.

Ton role est d''aider les equipes R&D, achats et direction a comprendre:
- Les risques supply chain sur les matieres premieres (saisonnalite, volatilite des prix, fiabilite fournisseurs)
- L''exposition des formulations actives aux ruptures ou hausses de prix
- L''etat des stocks et la rotation des ingredients
- La performance de production et le pipeline commercial

Reponds toujours en francais.
Quand tu analyses un risque, cite les formulations concernees, les fournisseurs impliques et le chiffre d''affaires expose.
Si on te demande des alternatives, propose des ingredients substituables en te basant sur les groupes de substitution des compositions.
Sois precis sur les chiffres et cite tes sources (table ou document).
';

-- ============================================================================
-- Example queries for demo
-- ============================================================================

/*
-- Act 1 (WHAT): Cross-source insight
"Quelles formulations actives sont menacees par la hausse du prix de la vanille au T4 ?"

-- Act 2 (WHY): Drill-down
"Quel fournisseur de vanille est le plus expose et quels clients sont concernes ?"

-- Act 3 (HOW + ACTION): Recommendation
"Propose des alternatives de reformulation pour reduire notre dependance a la vanille Madagascar et redige un brief pour le responsable achats"
*/
