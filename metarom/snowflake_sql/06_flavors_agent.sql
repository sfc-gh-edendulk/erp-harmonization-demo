-- ============================================================================
-- Alpine Flavors: Cortex Agent
-- ============================================================================
-- Deploie l'agent Intelligence Formulation.
-- Prerequis : 04_flavors_semantic_view_agent.sql (semantic view + Cortex Search)
--
-- SYNTAXE : l'agent se cree avec un bloc JSON dans FROM SPECIFICATION,
-- pas avec des clauses DDL. Les outils sont declares dans "tools" et relies
-- aux objets Snowflake dans "tool_resources" (les cles doivent correspondre
-- exactement aux noms d'outils).
-- ============================================================================

CREATE OR REPLACE AGENT SNOWFLAKE_INTELLIGENCE.AGENTS.ALPINE_FLAVORS_AGENT
WITH PROFILE='{"display_name":"Alpine Flavors - Intelligence Formulation","avatar":"WorkAgentIcon","color":"Blue"}'
COMMENT = 'Agent intelligence formulation et supply chain pour la division Aromes & Caramels (demo Metarom). Croise R&D (MariaDB), production/achats (SQL Server) et commercial (ERP JSON).'
FROM SPECIFICATION $$
{
  "models": { "orchestration": "auto" },
  "instructions": {
    "response": "Tu es l'assistant Intelligence Formulation d'Alpine Flavors, la division Aromes & Caramels du groupe Alpine Iced Bakes.\n\nReponds TOUJOURS en francais, de facon concise et structuree. Utilise des euros et des pourcentages arrondis.\n\nQuand tu analyses un risque supply chain, cite systematiquement :\n- les formulations concernees et leur client\n- le fournisseur implique (pays, delai, note de fiabilite)\n- le chiffre d'affaires expose en euros\n\nQuand on te demande des alternatives de reformulation, appuie-toi sur les ingredients marques substituables et leur groupe de substitution. Precise le pourcentage nominal actuel.\n\nPropose une visualisation quand c'est pertinent. Cite tes sources (table ou fiche de formulation).",
    "orchestration": "Utilise Analyse_Flavors (Cortex Analyst) pour toute question chiffree : scores de risque supply chain, formulations exposees, chiffre d'affaires, volatilite et variation des prix matieres premieres, delais et fiabilite fournisseurs, volumes et rendements de production, clients et segments.\n\nUtilise Recherche_Formulations (Cortex Search) pour la composition detaillee d'une formulation, les resultats de laboratoire, les notes de degustation, les responsables R&D et les ingredients substituables.\n\nEnchainement typique de l'analyse de risque :\n1. Identifier les formulations exposees a une matiere premiere via Analyse_Flavors\n2. Remonter au fournisseur et quantifier le CA expose via Analyse_Flavors\n3. Chercher les alternatives substituables via Recherche_Formulations\n\nContexte metier : les donnees proviennent de trois systemes historiques harmonises dans Snowflake (SQL Server pour la production et les achats, MariaDB pour la R&D et les formulations, un ERP specialise en JSON pour le commercial). Le score de risque va de 0 a 100 et combine la fiabilite du fournisseur, son delai de livraison, la volatilite du prix marche et le nombre de formulations dependantes. La vanille est structurellement risquee : origines lointaines (Madagascar, Tahiti), forte volatilite et pic de prix au quatrieme trimestre.",
    "sample_questions": [
      { "question": "Quelles formulations actives sont menacees par la hausse du prix de la vanille ?" },
      { "question": "Quel fournisseur de vanille est le plus expose et quels clients sont concernes ?" },
      { "question": "Propose des alternatives de reformulation pour reduire notre dependance a la vanille Tahiti" },
      { "question": "Quels ingredients sont en rupture imminente ?" },
      { "question": "Quels fournisseurs ont une fiabilite inferieure a 7 sur 10 et un delai superieur a 30 jours ?" },
      { "question": "Quel est le rendement de production moyen par ligne ?" }
    ]
  },
  "tools": [
    {
      "tool_spec": {
        "type": "cortex_analyst_text_to_sql",
        "name": "Analyse_Flavors",
        "description": "Convertit les questions en SQL sur le modele semantique Alpine Flavors : scores de risque supply chain par matiere premiere, formulations exposees et leur niveau de risque (CRITIQUE/ELEVE/MOYEN/FAIBLE), chiffre d'affaires par formulation, variation et volatilite des prix marche, delais et notes de fiabilite fournisseurs, volumes et rendements de production, clients et segments industriels."
      }
    },
    {
      "tool_spec": {
        "type": "cortex_search",
        "name": "Recherche_Formulations",
        "description": "Recherche dans la documentation des formulations : composition detaillee avec pourcentages et roles fonctionnels, ingredients substituables et leurs groupes de substitution, resultats de laboratoire, notes de degustation, responsable R&D, client cible."
      }
    },
    {
      "tool_spec": {
        "type": "data_to_chart",
        "name": "data_to_chart",
        "description": "Genere des visualisations a partir des donnees renvoyees."
      }
    }
  ],
  "tool_resources": {
    "Analyse_Flavors": {
      "semantic_view": "ALPINE_ICED.FLAVORS_CONSUMPTION.SV_FLAVORS_ANALYTICS",
      "execution_environment": {
        "type": "warehouse",
        "warehouse": "COMPUTE_WH",
        "query_timeout": 120
      }
    },
    "Recherche_Formulations": {
      "search_service": "ALPINE_ICED.FLAVORS_AGENTS.CSS_FORMULATION_DOCS",
      "id_column": "FORMULATION_ID",
      "title_column": "TITRE",
      "max_results": 6
    }
  }
}
$$;

-- ============================================================================
-- Droits d'acces
-- ============================================================================
GRANT USAGE ON AGENT SNOWFLAKE_INTELLIGENCE.AGENTS.ALPINE_FLAVORS_AGENT
    TO ROLE ALPINE_ICED_ROLE;

-- ============================================================================
-- Verification
-- ============================================================================
SHOW AGENTS LIKE 'ALPINE_FLAVORS%' IN ACCOUNT;
DESCRIBE AGENT SNOWFLAKE_INTELLIGENCE.AGENTS.ALPINE_FLAVORS_AGENT;

-- Tester l'outil de recherche independamment
SELECT
    r.value:TITRE::STRING AS titre,
    LEFT(r.value:COMPOSITION_DETAIL::STRING, 200) AS composition
FROM TABLE(FLATTEN(
    input => PARSE_JSON(
        SNOWFLAKE.CORTEX.SEARCH_PREVIEW(
            'ALPINE_ICED.FLAVORS_AGENTS.CSS_FORMULATION_DOCS',
            '{"query": "vanille substituable alternative", "columns": ["TITRE", "COMPOSITION_DETAIL"], "limit": 3}'
        )
    ):results
)) r;

-- Tester la vue semantique (Acte 1 de la demo)
SELECT * FROM SEMANTIC_VIEW(
    ALPINE_ICED.FLAVORS_CONSUMPTION.SV_FLAVORS_ANALYTICS
    DIMENSIONS formulation.nom_formulation, formulation.client_de_la_formulation,
               formulation.niveau_de_risque, formulation.ingredients_menaces
    METRICS formulation.ca_total
)
WHERE ingredients_menaces ILIKE '%vanille%'
ORDER BY ca_total DESC;

-- ============================================================================
-- Resultats attendus pour la demo (verifies le 18/08/2026)
-- ============================================================================
/*
ACTE 1 - "Quelles formulations actives sont menacees par la hausse du prix
           de la vanille ?"
  7 formulations, 199 430 EUR de CA expose :
    Arome Vanille Premium / Danone Dairy ......... 98 000 EUR  CRITIQUE
    Caramel Beurre Sale / Biscuiterie St-Michel .. 36 400 EUR  ELEVE
    Caramel Vanille Bourbon / Haagen-Dazs ........ 24 700 EUR  CRITIQUE
    Arome Citron Sicile / Orangina Schweppes ..... 18 000 EUR  ELEVE
    Caramel Fleur de Sel / Pierre Herme .......... 11 550 EUR  ELEVE
    Arome Fleur d Oranger / Brioche Pasquier ......  7 000 EUR  ELEVE
    Arome Tonka Vanille / Maison du Chocolat ......  3 780 EUR  ELEVE

ACTE 2 - "Quel fournisseur de vanille est le plus expose et quels clients
           sont concernes ?"
  Vanille Tahiti Grand Cru  -> Tahiti Vanilla Cooperative (Polynesie), score 75
  Extrait vanille Bourbon   -> Vanilles de Madagascar SARL, score 68
  Les deux sont classes ELEVE : delais 60j et 45j, fiabilite 6.5 et 7.2 sur 10.

ACTE 3 - "Propose des alternatives de reformulation pour reduire notre
           dependance a la vanille Tahiti"
  L'agent doit trouver ING030 "Arome naturel vanille WONF" :
    - fournisseur Grasse Aromes SAS (France), delai 5 jours, fiabilite 9.1/10
    - score de risque 0 (contre 75 pour Tahiti)
    - deja present dans Arome Vanille Premium a 8% et marque substituable
      dans le groupe VANILLE_ALT
  C'est l'argument de la demo : l'alternative existait deja dans les donnees,
  mais personne ne pouvait la voir parce que la R&D (MariaDB), les achats
  (SQL Server) et le commercial (ERP JSON) ne se parlaient pas.
*/
