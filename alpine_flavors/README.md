# Alpine Flavors — Division Arômes & Caramels

Démo Snowflake : consolidation de trois systèmes historiques, anticipation des
risques supply chain, et intelligence formulation par agent IA.

## Le scénario

Alpine Flavors est la division arômes et caramels du groupe Alpine Iced Bakes.
Elle fabrique des arômes et caramels sur mesure pour l'industrie agroalimentaire
(biscuiterie, laitier, boissons, confiserie).

Comme beaucoup d'industriels qui ont grandi par leurs produits plutôt que par
leur SI, la division cumule trois handicaps :

- **Trois systèmes qui ne se parlent pas** : SQL Server (production, achats),
  MariaDB (R&D, formulations), un ERP spécialisé exposant du JSON (commercial)
- **Aucune orchestration** : des flux ETL maison, un poste à temps plein
  consacré à les surveiller, des traitements qui tournent le weekend
- **Pas de BI opérationnelle** : les KPI n'atterrissent pas dans la bonne base,
  d'où de la double maintenance et du shadow IT

Cette démo montre comment Snowflake résout les trois, en trois actes.

## Arc de la démo

| Acte | Question | Ce qu'on démontre |
|---|---|---|
| **1. Consolider** | À quoi ressemble le désordre ? | Trois conventions de nommage incompatibles, dont du JSON imbriqué |
| **2. Anticiper** | Qu'est-ce qu'on peut prévoir ? | Score de risque supply chain, saisonnalité des prix, rotation des stocks |
| **3. Innover** | Qu'est-ce que ça débloque ? | Agent IA qui croise R&D, achats et commercial |

Le point d'orgue : l'agent identifie une alternative de reformulation **déjà
présente dans les données** — sourcée en France, 5 jours de délai, score de
risque 0 — face à une vanille Tahiti à 60 jours et 75 de risque. L'information
existait, la décision était impossible parce qu'elle traversait trois silos.

## Structure

```
alpine_flavors/
  snowflake_sql/
    01_flavors_schema_setup.sql        -- Schémas source (3 systèmes)
    02_flavors_sample_data.sql         -- Données synthétiques réalistes
    03_flavors_dynamic_tables.sql      -- Integration + Consumption
    04_flavors_semantic_view_agent.sql -- Vue sémantique + Cortex Search
    05_deploy_streamlit.sql            -- Déploiement du dashboard
    06_flavors_agent.sql               -- Cortex Agent
  dbt/
    dbt_project.yml                    -- Même logique, workflow gouverné
    models/staging/                    -- Modèles de staging par source
    models/marts/                      -- Dimensions + score de risque
    models/schema.yml                  -- Tests et documentation
  notebooks/
    alpine_flavors_ingestion_transformation.ipynb  -- Parcours technique (FR)
  streamlit/
    flavors_dashboard.py               -- Dashboard 5 onglets
    environment.yml
  slides/
    alpine_flavors_slides.html         -- Deck 10 slides (FR)
  DEMO_SCRIPT.md                       -- Talk track complet (20 min)
```

## Déploiement

### Pré-requis

- Base `ALPINE_ICED` existante (démo Alpine Iced Bakes)
- Un warehouse (`COMPUTE_WH` par défaut dans les scripts)
- Rôle avec `CREATE SCHEMA`, `CREATE DYNAMIC TABLE`, `CREATE SEMANTIC VIEW`,
  `CREATE CORTEX SEARCH SERVICE`, `CREATE AGENT`

### Étapes

1. **Exécuter les scripts SQL dans l'ordre** `01` → `06`.

2. **Vérifier que les Dynamic Tables se sont rafraîchies** :
   ```sql
   SELECT name, state, refresh_action, refresh_end_time
   FROM TABLE(ALPINE_ICED.INFORMATION_SCHEMA.DYNAMIC_TABLE_REFRESH_HISTORY())
   WHERE schema_name IN ('FLAVORS_INTEGRATION', 'FLAVORS_CONSUMPTION')
   QUALIFY ROW_NUMBER() OVER (PARTITION BY name ORDER BY refresh_end_time DESC NULLS LAST) = 1;
   ```
   Les 10 tables doivent être en `SUCCEEDED`.

3. **Déployer le dashboard** — voir `05_deploy_streamlit.sql`. Les fichiers
   s'uploadent depuis `streamlit/` :
   ```bash
   snow stage copy flavors_dashboard.py \
       @ALPINE_ICED.FLAVORS_CONSUMPTION.STREAMLIT_STAGE/flavors \
       --overwrite -c <connexion>
   ```

4. **Déployer le notebook** :
   ```bash
   cortex artifact create notebook "Alpine Flavors - Ingestion et Transformation" \
       notebooks/alpine_flavors_ingestion_transformation.ipynb -c <connexion>
   ```

5. **(Optionnel) Tester le projet dbt** :
   ```bash
   cd dbt && dbt run --profiles-dir . && dbt test --profiles-dir .
   ```

### Points de vigilance

- **`CREATE OR REPLACE` sur une Dynamic Table casse le lien avec ses
  dépendantes.** Celles-ci continuent de servir des données figées, sans
  erreur. Recréez les tables en aval après avoir remplacé une table en amont.
- **Les dates sont relatives à `CURRENT_DATE()`** dans les données
  d'exemple, pour que les KPI sur 12 mois restent alimentés quelle que soit la
  date de la démo.
- **Visibilité des objets** : si vous parcourez Snowsight avec un rôle autre
  que celui qui a créé les schémas, les objets sont invisibles sans erreur.
  Pensez aux `GRANT USAGE` / `GRANT SELECT`.

## Assets déployés

| Asset | Emplacement |
|---|---|
| Notebook | Workspace → `alpine_flavors_ingestion_transformation.ipynb` |
| Dashboard | Projects → Streamlit → `FLAVORS_DASHBOARD` |
| Agent | Snowflake Intelligence → `Alpine Flavors - Intelligence Formulation` |
| Vue sémantique | `ALPINE_ICED.FLAVORS_CONSUMPTION.SV_FLAVORS_ANALYTICS` |
| Cortex Search | `ALPINE_ICED.FLAVORS_AGENTS.CSS_FORMULATION_DOCS` |

## Chiffres clés de la démo

- 18 formulations actives, 2 en test
- 30 matières premières, 20 fournisseurs sur 4 continents
- ~505 000 EUR de CA sur 12 mois, 6 clients actifs
- ~199 000 EUR de CA exposé au risque vanille
- Score de risque : Vanille Tahiti 75, Vanille Bourbon 68, alternative WONF 0
