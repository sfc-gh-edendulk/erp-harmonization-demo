# Agent Instructions: Alpine Iced Bakes ERP Harmonization Demo

## Project Overview
Snowflake demo showcasing enterprise multi-ERP harmonization for Alpine Iced Bakes, a fictional CPG manufacturer. Demonstrates Dynamic Tables, Cortex AI, Semantic Views, and Cortex Agents consolidating data from 4 heterogeneous ERP systems across 25+ countries and 10 currencies.

## Snowflake Connection
- **Database**: ALPINE_ICED
- **Role**: ALPINE_ICED_ROLE
- **Warehouse**: ALPINE_ICED_WH (X-SMALL, auto-suspend 60s)

## ERP Systems
| System | Schema | Region | Countries | Key Differences |
|--------|--------|--------|-----------|-----------------|
| SAP ECC1 | RAW_ECC1 | Southern Europe | FR, BE, ES, IT, PT, DE, CH, AT | CUSTOMER_ID, NAME, EUR only |
| SAP ECC2 | RAW_ECC2 | Northern Europe | UK, NL, DE, SE, NO, DK, PL, IE, FI, CZ | KUNNR, NAME1, multi-currency (EUR, GBP) |
| Oracle EBS | RAW_ORACLE_EBS | North America | US, CA, MX | CUST_ACCOUNT_ID, ACCOUNT_NAME, USD |
| Microsoft D365 | RAW_D365 | Asia-Pacific | JP, AU, SG, IN, KR | AccountNum, Name, multi-currency (JPY, AUD, SGD, INR, KRW) |

## SQL Execution Order
Run scripts in this order for a fresh setup:
1. `snowflake_sql/01_environment_setup.sql`
2. `snowflake_sql/01b_additional_erp_setup.sql`
3. `snowflake_sql/02_sample_data.sql`
4. `snowflake_sql/02b_generate_timeseries_sales.sql`
5. `snowflake_sql/02c_additional_erp_data.sql`
6. `snowflake_sql/01c_four_erp_integration.sql`
7. `snowflake_sql/04_semantic_view.sql`
8. `snowflake_sql/05_cortex_search_customer_matching.sql`
9. `snowflake_sql/06_agent_setup.sql`
10. `snowflake_sql/10_cortex_ml_features.sql`

## Key Snowflake Objects

### Dynamic Tables (auto-refresh pipeline)
- `INTEGRATION.DIM_CUSTOMER` — Harmonized customer master from all 4 ERPs
- `INTEGRATION.DIM_MATERIAL` — Harmonized product master
- `INTEGRATION.FACT_SALES` — Unified sales with FX normalization to EUR
- `CONSUMPTION.DT_SALES_OVERVIEW` — BI-ready detail view
- `CONSUMPTION.DT_SALES_BY_COUNTRY_PRODUCT` — Aggregated view
- `CONSUMPTION.DT_SALES_WITH_PROMO` — Sales + promotion analysis

### Cortex Services
- `INTEGRATION.CSS_CUSTOMER_MATCHING` — Cortex Search for fuzzy matching
- `CONSUMPTION.SV_SALES_ANALYTICS` — Semantic View for NL queries

### Configuration Tables
- `INTEGRATION.MATCHING_RULES` — Adaptive matching strategies per ERP pair
- `INTEGRATION.CURRENCY_RATES` — FX rates for multi-currency normalization

## File Structure
```
erp-harmonization-demo/
├── snowflake_sql/           # SQL setup and data scripts (run in order)
├── notebooks/               # Snowflake Notebooks (ipynb)
├── streamlit/               # Streamlit dashboard
├── semantic_models/         # YAML semantic model
├── docs/                    # Architecture and guides
├── data/                    # CSV data files
├── img/                     # Branding images
├── README.md                # Project documentation
├── DEPLOYMENT.md            # Full deployment guide
└── agent.md                 # This file
```

## Development Conventions
- SQL files use `CREATE OR REPLACE` for idempotency
- Dynamic Tables use `TARGET_LAG` for auto-refresh
- All amounts normalized to EUR via INTEGRATION.CURRENCY_RATES
- Customer dedup uses EMBED_TEXT_768 + VECTOR_COSINE_SIMILARITY

## Known Issues
- `09_row_level_security_setup.sql`: `ADD ROW ACCESS POLICY` statements will fail on re-run if policies are already attached. Drop policies first.
- `VW_SALES_ANOMALIES` cannot exist as a persistent view because `DETECT_ANOMALIES` cannot be in a `CREATE VIEW` statement. The notebook calls it directly.
- Cortex Agent setup (`06_agent_setup.sql`) may require preview access.
