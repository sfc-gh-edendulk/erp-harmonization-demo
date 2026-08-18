# Alpine Flavors - Demo Metarom

Demo Snowflake pour Metarom (presentation du 24 septembre 2026, Snow + dbt).

## Contexte

Alpine Flavors est une division fictive du groupe Alpine Iced Bakes qui fabrique des aromes et caramels sur mesure. Elle calque le profil de Metarom : 3 systemes legacy (SQL Server, MariaDB, ERP JSON), pas d'orchestration, 1 ETP sur les flux, zero BI operationnelle.

## Structure

```
metarom/
  snowflake_sql/
    01_flavors_schema_setup.sql       -- Schemas source (3 systemes)
    02_flavors_sample_data.sql        -- Donnees synthetiques realistes
    03_flavors_dynamic_tables.sql     -- Integration + Consumption (Dynamic Tables)
    04_flavors_semantic_view_agent.sql -- Semantic View + Cortex Agent
  dbt/
    dbt_project.yml
    models/staging/                   -- Staging models (meme logique, workflow dbt)
    models/marts/                     -- Marts (dimensions + risque supply chain)
    models/schema.yml                 -- Tests + documentation
  streamlit/
    flavors_dashboard.py              -- Dashboard 5 onglets
  slides/
    metarom_demo_slides.html          -- Deck HTML (10 slides, FR)
  DEMO_SCRIPT.md                      -- Talk track complet (20 min)
```

## Deploiement

### Pre-requis

- Acces a un compte Snowflake avec role ALPINE_ICED_ROLE (ou equivalent)
- Warehouse ALPINE_ICED_WH (X-SMALL suffit)
- Database ALPINE_ICED existante (du demo principal)

### Etapes

1. Executer les scripts SQL dans l'ordre :
   ```
   01_flavors_schema_setup.sql
   02_flavors_sample_data.sql
   03_flavors_dynamic_tables.sql
   04_flavors_semantic_view_agent.sql
   ```

2. Verifier que les Dynamic Tables se sont rafraichies :
   ```sql
   SELECT name, refresh_state
   FROM TABLE(INFORMATION_SCHEMA.DYNAMIC_TABLE_REFRESH_HISTORY(
     NAME_PREFIX => 'ALPINE_ICED.FLAVORS_'
   ));
   ```

3. Deployer le Streamlit :
   ```sql
   CREATE STREAMLIT ALPINE_ICED.FLAVORS_CONSUMPTION.FLAVORS_DASHBOARD
     FROM 'snow://workspace/metarom/streamlit'
     MAIN_FILE = 'flavors_dashboard.py'
     QUERY_WAREHOUSE = 'ALPINE_ICED_WH';
   ```

4. (Optionnel) Tester le dbt project :
   ```bash
   cd metarom/dbt
   dbt run --profiles-dir .
   dbt test --profiles-dir .
   ```

## Arc de la demo

| Acte | Question agent | Ce que ca prouve |
|------|---------------|------------------|
| WHAT | "Quelles formulations sont menacees par la hausse de la vanille au T4 ?" | Croise 3 systemes |
| WHY | "Quel fournisseur est le plus expose ?" | L'agent raisonne |
| HOW | "Propose alternatives + envoie un brief achats" | Snowflake agit |
