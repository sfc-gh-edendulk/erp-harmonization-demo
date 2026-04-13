# Deployment Guide: Alpine Iced Bakes ERP Harmonization Demo

## Prerequisites

### Snowflake Account
- **Edition**: Enterprise (or higher) — required for Row Access Policies and Dynamic Tables
- **Region**: Any region with Cortex AI availability ([Cortex region matrix](https://docs.snowflake.com/en/user-guide/snowflake-cortex/llm-functions#availability))
- **Cloud**: AWS, Azure, or GCP

### Roles and Permissions
- `ACCOUNTADMIN` or a role with:
  - `CREATE DATABASE`
  - `CREATE WAREHOUSE`
  - `CREATE ROLE`
  - `MANAGE GRANTS`
  - `CREATE DYNAMIC TABLE`
  - `CREATE CORTEX SEARCH SERVICE`
  - `CREATE SEMANTIC VIEW`

### Warehouse
- Minimum size: `XSMALL`
- Auto-suspend: 60 seconds recommended

### Cortex AI Models Required
- `e5-base-v2` (embeddings)
- `llama3.1-70b` or similar (classification, translation)
- Anomaly Detection (Snowflake ML)

## Estimated Credits

| Component | Credits | Notes |
|---|---|---|
| Table creation + data load | < 1 | One-time, XSMALL warehouse |
| Dynamic Table refresh | < 1 | One-time initial + incremental |
| Cortex AI features (embeddings, classify, translate) | ~1-2 | One-time batch processing |
| Anomaly Detection model training | ~0.5 | One-time |
| Cortex Search Service | ~0.5/hour | Runs continuously while active |
| Streamlit app | ~0.5/hour | While users are connected |
| **Total for full deployment + 1-hour demo** | **~5-7 credits** | |

To minimize cost, suspend Dynamic Tables and drop the Cortex Search Service when not demoing (see Cleanup section).

## Deployment

### Step-by-Step (run in order)

Open a Snowflake worksheet and run each script. Scripts use `CREATE OR REPLACE` and are safe to re-run.

#### Step 1: Core Environment
```sql
-- Creates: database ALPINE_ICED, warehouse ALPINE_ICED_WH, role ALPINE_ICED_ROLE
-- Creates: RAW schemas (RAW_ECC1, RAW_ECC2, NON_SAP), INTEGRATION, CONSUMPTION
-- Creates: tables, Dynamic Tables for 2-ERP harmonization
@snowflake_sql/01_environment_setup.sql
```

#### Step 2: Additional ERPs
```sql
-- Creates: RAW_ORACLE_EBS, RAW_D365 schemas and tables
-- Creates: CURRENCY_RATES, MATCHING_RULES reference tables
@snowflake_sql/01b_additional_erp_setup.sql
```

#### Step 3: SAP Sample Data
```sql
-- Loads: ECC1 + ECC2 customers, materials, sales orders
@snowflake_sql/02_sample_data.sql
```

#### Step 4: Time-Series Sales
```sql
-- Creates: Python stored procedure for realistic time-series generation
-- Generates: 3 years of daily sales data with seasonal patterns
@snowflake_sql/02b_generate_timeseries_sales.sql
```

#### Step 5: Oracle + D365 Data
```sql
-- Loads: Oracle EBS + D365 customers, materials, sales orders
@snowflake_sql/02c_additional_erp_data.sql
```

#### Step 6: 4-ERP Integration
```sql
-- Replaces: Dynamic Tables with 4-ERP versions
-- Creates: Cross-ERP matching views, customer MDQ views
@snowflake_sql/01c_four_erp_integration.sql
```

#### Step 7: Semantic View
```sql
-- Creates: SV_SALES_ANALYTICS semantic view for Cortex Analyst
@snowflake_sql/04_semantic_view.sql
```

#### Step 8: Cortex Search
```sql
-- Creates: CSS_CUSTOMER_MATCHING search service
@snowflake_sql/05_cortex_search_customer_matching.sql
```

#### Step 9: Cortex Agent
```sql
-- Creates: ALPINE_SALES_AGENT (may require preview access)
@snowflake_sql/06_agent_setup.sql
```

#### Step 10: Cortex AI + ML
```sql
-- Creates: Embedding views, AI classification, translation, anomaly detection
@snowflake_sql/10_cortex_ml_features.sql
```

#### Optional: Row-Level Security
```sql
-- Creates: Regional roles (NORTH/SOUTH/GLOBAL) + row access policies
@snowflake_sql/09_row_level_security_setup.sql
```

#### Optional: Data Sharing
```sql
-- Creates: ALPINE_ICED_SHARE for cross-account sharing
@snowflake_sql/03_data_sharing_setup.sql
```

## What This Demo Creates

### New Objects (created by deployment scripts)

| Object Type | Count | Names |
|---|---|---|
| Database | 1 | `ALPINE_ICED` |
| Warehouse | 1 | `ALPINE_ICED_WH` (XSMALL) |
| Role | 1+ | `ALPINE_ICED_ROLE` (+ optional regional roles) |
| Schemas | 8 | RAW_ECC1, RAW_ECC2, RAW_ORACLE_EBS, RAW_D365, NON_SAP, INTEGRATION, CONSUMPTION, PUBLIC |
| Tables | 18 | Customer, material, sales tables per ERP |
| Dynamic Tables | 6 | DIM_CUSTOMER, DIM_MATERIAL, FACT_SALES, DT_SALES_* |
| Views | 28 | Integration + consumption views |
| Semantic View | 1 | SV_SALES_ANALYTICS |
| Cortex Search | 1 | CSS_CUSTOMER_MATCHING |
| ML Model | 1 | ALPINE_SALES_ANOMALY_MODEL |
| Stored Procedures | 3 | Data generation + utilities |

### Expected Objects (must exist before deployment)
| Object | Why | Minimum Spec |
|---|---|---|
| `ACCOUNTADMIN` role | Creates database, warehouse, roles | Built-in |

All other objects are created by the scripts.

## Post-Deployment Verification

```sql
USE ROLE ALPINE_ICED_ROLE;
USE DATABASE ALPINE_ICED;
USE WAREHOUSE ALPINE_ICED_WH;

-- Check Dynamic Tables are running
SHOW DYNAMIC TABLES IN SCHEMA INTEGRATION;
SHOW DYNAMIC TABLES IN SCHEMA CONSUMPTION;

-- Verify data
SELECT COUNT(*) FROM INTEGRATION.DIM_CUSTOMER;     -- Should be > 100
SELECT COUNT(*) FROM INTEGRATION.FACT_SALES;         -- Should be > 1000
SELECT COUNT(*) FROM CONSUMPTION.DT_SALES_OVERVIEW;  -- Should match FACT_SALES

-- Test Cortex Search
SELECT * FROM INTEGRATION.VW_CUSTOMER_MATCH_SUGGESTIONS LIMIT 5;

-- Test Semantic View (via Snowflake Intelligence or Cortex Analyst)
-- Ask: "What was total revenue in 2024?"
```

## Running the Demo Notebook

1. Upload `notebooks/alpine_iced_harmonization_demo.ipynb` to Snowsight (Notebooks → Import)
2. Select warehouse `ALPINE_ICED_WH` and role `ALPINE_ICED_ROLE`
3. Run cells sequentially (15-minute walkthrough)

Alternatively, if you have Git integration set up, uncomment and configure the Git Repository section in `01_environment_setup.sql`.

## Troubleshooting

| Issue | Cause | Fix |
|---|---|---|
| `Cortex functions not available` | Region doesn't support Cortex | Deploy to a supported region |
| `Insufficient privileges` | Role lacks CREATE permissions | Run with ACCOUNTADMIN |
| `Dynamic Table UPSTREAM_FAILED` | Dependency not yet created | Run scripts in order (01 → 01b → 02 → ... → 01c) |
| `Anomaly detection model error` | Model not yet trained | Run `10_cortex_ml_features.sql` |
| `Search service not returning results` | Service still initializing | Wait 1-2 minutes after creation |
| `ROW ACCESS POLICY already attached` | Running 09_rls script twice | Drop policies first, then re-run |

## Cleanup

To remove all demo objects and stop credit consumption:

```sql
-- Option 1: Drop everything at once
DROP DATABASE IF EXISTS ALPINE_ICED;
DROP WAREHOUSE IF EXISTS ALPINE_ICED_WH;
DROP ROLE IF EXISTS ALPINE_ICED_ROLE;
DROP ROLE IF EXISTS ALPINE_NORTH_ROLE;
DROP ROLE IF EXISTS ALPINE_SOUTH_ROLE;
DROP ROLE IF EXISTS ALPINE_GLOBAL_ROLE;

-- Option 2: Suspend (keep objects, stop credits)
ALTER WAREHOUSE ALPINE_ICED_WH SUSPEND;
ALTER DYNAMIC TABLE ALPINE_ICED.INTEGRATION.DIM_CUSTOMER SUSPEND;
ALTER DYNAMIC TABLE ALPINE_ICED.INTEGRATION.DIM_MATERIAL SUSPEND;
ALTER DYNAMIC TABLE ALPINE_ICED.INTEGRATION.FACT_SALES SUSPEND;
ALTER DYNAMIC TABLE ALPINE_ICED.CONSUMPTION.DT_SALES_OVERVIEW SUSPEND;
ALTER DYNAMIC TABLE ALPINE_ICED.CONSUMPTION.DT_SALES_BY_COUNTRY_PRODUCT SUSPEND;
ALTER DYNAMIC TABLE ALPINE_ICED.CONSUMPTION.DT_SALES_WITH_PROMO SUSPEND;
DROP CORTEX SEARCH SERVICE IF EXISTS ALPINE_ICED.INTEGRATION.CSS_CUSTOMER_MATCHING;
```

**Important**: Cortex Search Services and Dynamic Tables consume credits while active. Always suspend or drop them when not in use.
