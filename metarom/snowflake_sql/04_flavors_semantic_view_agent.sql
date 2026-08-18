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
TABLES (
    formulation AS ALPINE_ICED.FLAVORS_CONSUMPTION.DT_FORMULATION_RISQUE
        PRIMARY KEY (formulation_id)
        COMMENT = 'Formulations actives avec exposition au risque supply chain',
    risque AS ALPINE_ICED.FLAVORS_CONSUMPTION.DT_RISQUE_SUPPLY_CHAIN
        PRIMARY KEY (ingredient_id)
        COMMENT = 'Score de risque par ingredient et fournisseur',
    production AS ALPINE_ICED.FLAVORS_INTEGRATION.FACT_PRODUCTION
        PRIMARY KEY (production_id)
        COMMENT = 'Ordres de production',
    client AS ALPINE_ICED.FLAVORS_INTEGRATION.DIM_CLIENT
        PRIMARY KEY (client_id)
        COMMENT = 'Clients de la division Flavors'
)
RELATIONSHIPS (
    production_to_formulation AS production (formulation_id) REFERENCES formulation (formulation_id)
)
FACTS (
    formulation.score_risque_max AS risque_max_ingredient
        COMMENT = 'Score de risque le plus eleve parmi les ingredients de la formulation',
    formulation.chiffre_affaires AS ca_12_mois_eur
        COMMENT = 'Chiffre affaires sur 12 mois',
    risque.score_risque_ingredient AS score_risque
        COMMENT = 'Score de risque 0-100',
    risque.variation_prix AS variation_prix_3m_pct
        COMMENT = 'Variation du prix marche sur 3 mois en pourcentage',
    risque.volatilite AS indice_volatilite
        COMMENT = 'Indice de volatilite du prix',
    risque.delai_fournisseur AS delai_moyen_jours
        COMMENT = 'Delai de livraison moyen en jours',
    risque.fiabilite AS note_fiabilite
        COMMENT = 'Note de fiabilite du fournisseur sur 10',
    production.quantite AS quantite_kg
        COMMENT = 'Quantite produite en kg',
    production.rendement AS rendement_pct
        COMMENT = 'Rendement de production en pourcentage'
)
DIMENSIONS (
    formulation.nom_formulation AS formulation_nom
        COMMENT = 'Nom de la formulation',
    formulation.type_de_produit AS type_produit
        COMMENT = 'Type: CARAMEL, AROME, FOURRAGE, NAPPAGE',
    formulation.client_de_la_formulation AS client_cible
        COMMENT = 'Client cible de la formulation',
    formulation.niveau_de_risque AS niveau_risque_global
        COMMENT = 'CRITIQUE, ELEVE, MOYEN ou FAIBLE',
    formulation.ingredients_menaces AS ingredients_a_risque
        COMMENT = 'Liste des ingredients avec score de risque superieur a 50',
    risque.nom_ingredient AS ingredient_nom
        COMMENT = 'Nom de la matiere premiere',
    risque.famille_ingredient AS famille
        COMMENT = 'Famille: VANILLE, CACAO, SUCRE, LAITIER, FRUIT, etc',
    risque.origine_ingredient AS origine
        COMMENT = 'Pays d origine de la matiere premiere',
    risque.nom_fournisseur AS fournisseur_nom
        COMMENT = 'Raison sociale du fournisseur',
    risque.pays_du_fournisseur AS fournisseur_pays
        COMMENT = 'Pays du fournisseur',
    risque.niveau_risque_fournisseur AS risque_fournisseur
        COMMENT = 'Classification du risque fournisseur',
    production.date_de_production AS date_debut
        COMMENT = 'Date de debut de production',
    production.statut_de_production AS statut
        COMMENT = 'Statut de l ordre de production',
    production.ligne AS ligne_production
        COMMENT = 'Ligne de production utilisee',
    client.nom_client AS raison_sociale
        COMMENT = 'Raison sociale du client',
    client.segment_client AS segment
        COMMENT = 'Segment industriel du client',
    client.pays_client AS pays
        COMMENT = 'Pays du client'
)
METRICS (
    risque.risque_moyen AS AVG(risque.score_risque_ingredient)
        COMMENT = 'Score de risque moyen sur les ingredients',
    risque.risque_maximum AS MAX(risque.score_risque_ingredient)
        COMMENT = 'Score de risque maximum',
    risque.nb_ingredients_critiques AS COUNT(CASE WHEN risque.score_risque_ingredient > 50 THEN 1 END)
        COMMENT = 'Nombre d ingredients avec un score de risque superieur a 50',
    production.production_totale_kg AS SUM(production.quantite)
        COMMENT = 'Volume total produit en kg',
    production.rendement_moyen AS AVG(production.rendement)
        COMMENT = 'Rendement moyen de production',
    production.nb_ordres AS COUNT(production.production_id)
        COMMENT = 'Nombre d ordres de production',
    formulation.ca_total AS SUM(formulation.chiffre_affaires)
        COMMENT = 'Chiffre affaires total sur 12 mois'
)
COMMENT = 'Vue semantique Alpine Flavors - analyse des formulations, risques supply chain et production pour la division aromes et caramels. Permet les requetes en langage naturel en francais.';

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
-- CORTEX AGENT
-- ============================================================================
-- Note: agent syntax varies by account/version. If CREATE AGENT is unavailable,
-- create the agent through Snowsight UI (AI & ML > Agents) using:
--   - Tool 1: Cortex Analyst on ALPINE_ICED.FLAVORS_CONSUMPTION.SV_FLAVORS_ANALYTICS
--   - Tool 2: Cortex Search on ALPINE_ICED.FLAVORS_AGENTS.CSS_FORMULATION_DOCS
--   - System prompt: see below

/*
SYSTEM PROMPT (a coller dans l'UI si necessaire):

Tu es l'assistant intelligence formulation d'Alpine Flavors, la division aromes et
caramels du groupe Alpine Iced Bakes.

Ton role est d'aider les equipes R&D, achats et direction a comprendre :
- Les risques supply chain sur les matieres premieres (saisonnalite, volatilite des
  prix, fiabilite des fournisseurs)
- L'exposition des formulations actives aux ruptures ou hausses de prix
- L'etat des stocks et la rotation des ingredients
- La performance de production et le pipeline commercial

Regles :
- Reponds toujours en francais.
- Quand tu analyses un risque, cite les formulations concernees, les fournisseurs
  impliques et le chiffre d'affaires expose.
- Si on te demande des alternatives, propose des ingredients substituables en te
  basant sur les groupes de substitution des compositions.
- Sois precis sur les chiffres et cite tes sources (table ou document).
*/

-- ============================================================================
-- QUESTIONS DE DEMO (arc en trois actes)
-- ============================================================================
/*
ACTE 1 - WHAT (insight cross-source) :
  "Quelles formulations actives sont menacees par la hausse du prix de la vanille ?"
  Attendu : Arome Vanille Premium (Danone, 98K EUR), Caramel Vanille Bourbon
  (Haagen-Dazs, 24.7K EUR), Caramel Beurre Sale (Saint-Michel, 36.4K EUR)...
  Total expose : ~174K EUR

ACTE 2 - WHY (drill-down) :
  "Quel fournisseur de vanille est le plus expose et quels clients sont concernes ?"
  Attendu : Tahiti Vanilla Cooperative (score 75, delai 60j, fiabilite 6.5/10) et
  Vanilles de Madagascar (score 60, present dans 5 formulations)

ACTE 3 - HOW + ACTION (recommandation + action MCP) :
  "Propose des alternatives de reformulation pour reduire notre dependance a la
   vanille et redige un brief pour le responsable achats"
  Attendu : proposer ING030 (arome vanille WONF, substituable groupe VANILLE_ALT),
  diversifier vers Madagascar, puis generer le brief via MCP (email / Google Doc)
*/
