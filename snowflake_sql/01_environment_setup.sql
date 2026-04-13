-- ============================================================================
-- Alpine Iced Bakes Snowflake Demo - Environment Setup
-- ============================================================================
-- This script creates all objects needed for the CPG harmonisation demo.
-- Prerequisites: An existing Git API integration (see FILL IN sections below).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- SECTION 1: Role & Permissions (run as ACCOUNTADMIN)
-- ----------------------------------------------------------------------------
USE ROLE ACCOUNTADMIN;
SET USERNAME = (SELECT CURRENT_USER());

CREATE OR REPLACE ROLE ALPINE_ICED_ROLE
  COMMENT = 'Role for Alpine Iced Bakes demo users';

GRANT CREATE DATABASE ON ACCOUNT TO ROLE ALPINE_ICED_ROLE;
GRANT CREATE WAREHOUSE ON ACCOUNT TO ROLE ALPINE_ICED_ROLE;
GRANT ROLE ALPINE_ICED_ROLE TO USER IDENTIFIER($USERNAME);

USE ROLE ALPINE_ICED_ROLE;

-- ----------------------------------------------------------------------------
-- SECTION 2: Warehouse & Database
-- ----------------------------------------------------------------------------
CREATE OR REPLACE WAREHOUSE ALPINE_ICED_WH
  WITH
    WAREHOUSE_SIZE = 'XSMALL'
    AUTO_SUSPEND = 60
    AUTO_RESUME = TRUE
    INITIALLY_SUSPENDED = TRUE
    COMMENT = 'Demo warehouse for Alpine Iced Bakes harmonisation scenario';

CREATE OR REPLACE DATABASE ALPINE_ICED
  COMMENT = 'Snowflake demo environment for Alpine Iced Bakes';

USE WAREHOUSE ALPINE_ICED_WH;
USE DATABASE ALPINE_ICED;

-- ----------------------------------------------------------------------------
-- SECTION 3: Schemas
-- ----------------------------------------------------------------------------
CREATE OR REPLACE SCHEMA RAW_ECC1 COMMENT = 'Southern Europe ERP landing layer';
CREATE OR REPLACE SCHEMA RAW_ECC2 COMMENT = 'Northern Europe ERP landing layer';
CREATE OR REPLACE SCHEMA NON_SAP COMMENT = 'Non-SAP data sources (marketing, promotions, etc.)';
CREATE OR REPLACE SCHEMA INTEGRATION COMMENT = 'Harmonised canonical layer';
CREATE OR REPLACE SCHEMA CONSUMPTION COMMENT = 'Power BI ready presentation layer';

-- ----------------------------------------------------------------------------
-- SECTION 4: Git Repository Integration
-- ----------------------------------------------------------------------------
-- FILL IN: Replace <YOUR_GIT_API_INTEGRATION> with your existing Git API integration name.
-- Example: If you already have an integration called MY_GIT_INTEGRATION, use that.
-- If you need to create one, uncomment and customise the block below.

/*
USE ROLE ACCOUNTADMIN;
GRANT CREATE INTEGRATION ON ACCOUNT TO ROLE ALPINE_ICED_ROLE;
USE ROLE ALPINE_ICED_ROLE;

CREATE OR REPLACE API INTEGRATION ALPINE_ICED_GIT_INTEGRATION
  API_PROVIDER = git_https_api
  API_ALLOWED_PREFIXES = ('https://github.com/<your-org-or-user>')
  ENABLED = TRUE
  COMMENT = 'Git integration for Alpine Iced Bakes demo repository';
*/

USE SCHEMA ALPINE_ICED.PUBLIC;

USE ROLE ACCOUNTADMIN; 

-- (Optional) Git Integration: update these values for your environment
-- GRANT USAGE ON INTEGRATION <YOUR_GIT_API_INTEGRATION> TO ROLE ALPINE_ICED_ROLE;
-- GRANT CREATE GIT REPOSITORY ON SCHEMA ALPINE_ICED.PUBLIC TO ROLE ALPINE_ICED_ROLE;
-- GRANT USAGE ON SECRET <YOUR_DB.SCHEMA.GIT_SECRET> TO ROLE ALPINE_ICED_ROLE;
--
-- USE ROLE ALPINE_ICED_ROLE;
-- CREATE OR REPLACE GIT REPOSITORY ALPINE_ICED_REPO
--   ORIGIN = '<YOUR_REPO_URL>'
--   API_INTEGRATION = <YOUR_GIT_API_INTEGRATION>
--   GIT_CREDENTIALS = <YOUR_DB.SCHEMA.GIT_SECRET>
--   COMMENT = 'Alpine Iced Bakes demo repository';
-- ALTER GIT REPOSITORY ALPINE_ICED_REPO FETCH;

-- ----------------------------------------------------------------------------
-- SECTION 5: (Optional) Create Notebook from Git Repository
-- Uncomment and update if using Git integration
-- ----------------------------------------------------------------------------
-- CREATE OR REPLACE NOTEBOOK ALPINE_ICED.PUBLIC.ALPINE_ICED_NOTEBOOK
--   FROM '@ALPINE_ICED.PUBLIC.ALPINE_ICED_REPO/branches/main/notebooks/'
--   MAIN_FILE = 'alpine_iced_harmonization_demo.ipynb'
--   QUERY_WAREHOUSE = ALPINE_ICED_WH
--   COMMENT = 'Interactive demo notebook';

-- Verify notebook creation
SHOW NOTEBOOKS IN SCHEMA ALPINE_ICED.PUBLIC;

-- Grant access to ACCOUNTADMIN for visibility
USE ROLE ACCOUNTADMIN;
GRANT USAGE ON DATABASE ALPINE_ICED TO ROLE ACCOUNTADMIN;
GRANT USAGE ON SCHEMA ALPINE_ICED.PUBLIC TO ROLE ACCOUNTADMIN;
USE ROLE ALPINE_ICED_ROLE;

-- ----------------------------------------------------------------------------
-- SECTION 6: RAW Layer Tables
-- ----------------------------------------------------------------------------
USE SCHEMA RAW_ECC1;

CREATE OR REPLACE TABLE CUSTOMER (
  CUSTOMER_ID STRING NOT NULL,
  NAME STRING,
  CITY STRING,
  COUNTRY STRING,
  CUSTOMER_GROUP STRING,
  IS_ACTIVE BOOLEAN,
  CREATED_AT TIMESTAMP_NTZ,
  CONSTRAINT PK_CUSTOMER PRIMARY KEY (CUSTOMER_ID)
);

CREATE OR REPLACE TABLE MATERIAL (
  MATERIAL_ID STRING NOT NULL,
  DESCRIPTION STRING,
  PLANT STRING,
  BASE_UOM STRING,
  PRODUCT_GROUP STRING,
  CONSTRAINT PK_MATERIAL PRIMARY KEY (MATERIAL_ID)
);

CREATE OR REPLACE TABLE SALES_ORDER (
  SO_ID STRING NOT NULL,
  SO_ITEM NUMBER(18,0) NOT NULL,
  CUSTOMER_ID STRING,
  MATERIAL_ID STRING,
  ORDER_DATE DATE,
  QTY NUMBER(18,3),
  NET_AMOUNT_EUR NUMBER(18,2),
  COUNTRY STRING,
  CONSTRAINT PK_SALES_ORDER PRIMARY KEY (SO_ID, SO_ITEM)
);

USE SCHEMA RAW_ECC2;

CREATE OR REPLACE TABLE CUSTOMER (
  KUNNR STRING NOT NULL,
  NAME1 STRING,
  CITY STRING,
  COUNTRY_CODE STRING,
  SEGMENT STRING,
  STATUS STRING,
  CREATED_ON DATE,
  CONSTRAINT PK_CUSTOMER PRIMARY KEY (KUNNR)
);

CREATE OR REPLACE TABLE MATERIAL (
  MATNR STRING NOT NULL,
  MAKTX STRING,
  PLANT STRING,
  UOM STRING,
  CATEGORY STRING,
  CONSTRAINT PK_MATERIAL PRIMARY KEY (MATNR)
);

CREATE OR REPLACE TABLE SALES_ORDER (
  VBELN STRING NOT NULL,
  POSNR NUMBER(18,0) NOT NULL,
  KUNNR STRING,
  MATNR STRING,
  DOC_DATE DATE,
  QTY NUMBER(18,3),
  AMOUNT_LOCAL NUMBER(18,2),
  CURRENCY STRING,
  COUNTRY_CODE STRING,
  CONSTRAINT PK_SALES_ORDER PRIMARY KEY (VBELN, POSNR)
);

-- ----------------------------------------------------------------------------
-- SECTION 6b: Non-SAP Layer Tables
-- ----------------------------------------------------------------------------
USE SCHEMA NON_SAP;

CREATE OR REPLACE TABLE PROMOTION_SPEND (
  PROMO_ID STRING NOT NULL,
  COUNTRY STRING,
  START_DATE DATE,
  END_DATE DATE,
  PRODUCT_GROUP STRING,
  SPEND_EUR NUMBER(18,2),
  CONSTRAINT PK_PROMOTION_SPEND PRIMARY KEY (PROMO_ID)
);

-- ----------------------------------------------------------------------------
-- SECTION 7: Integration Layer Dynamic Tables
-- ----------------------------------------------------------------------------
-- The INTEGRATION layer uses Dynamic Tables to automatically harmonize
-- data from both ERP systems. When new orders are inserted into RAW_ECC1
-- or RAW_ECC2, these dynamic tables auto-refresh.
-- ----------------------------------------------------------------------------
USE SCHEMA INTEGRATION;
-- DIM_CUSTOMER: Harmonized customer master (matches on NAME + COUNTRY)
CREATE OR REPLACE DYNAMIC TABLE DIM_CUSTOMER
  TARGET_LAG = '30 minutes'
  WAREHOUSE = ALPINE_ICED_WH
  REFRESH_MODE = AUTO
AS
WITH ecc1 AS (
  SELECT CUSTOMER_ID, NAME, COUNTRY, CUSTOMER_GROUP, IS_ACTIVE
  FROM RAW_ECC1.CUSTOMER
),
ecc2 AS (
  SELECT KUNNR, NAME1, COUNTRY_CODE, SEGMENT, STATUS
  FROM RAW_ECC2.CUSTOMER
),
matched AS (
  SELECT
    e1.CUSTOMER_ID AS CUSTOMER_ID_ECC1,
    e2.KUNNR AS CUSTOMER_ID_ECC2,
    e1.NAME AS CUSTOMER_NAME,
    e1.COUNTRY,
    COALESCE(NULLIF(e2.SEGMENT, ''), e1.CUSTOMER_GROUP) AS SEGMENT,
    CASE WHEN COALESCE(e1.IS_ACTIVE, FALSE) OR UPPER(COALESCE(e2.STATUS, 'I')) = 'A' THEN TRUE ELSE FALSE END AS IS_ACTIVE,
    'ECC1+ECC2' AS SOURCE_SYSTEMS
  FROM ecc1 e1
  JOIN ecc2 e2
    ON UPPER(TRIM(e1.NAME)) = UPPER(TRIM(e2.NAME1))
   AND UPPER(TRIM(e1.COUNTRY)) = UPPER(TRIM(e2.COUNTRY_CODE))
),
ecc1_only AS (
  SELECT
    e1.CUSTOMER_ID AS CUSTOMER_ID_ECC1,
    NULL AS CUSTOMER_ID_ECC2,
    e1.NAME AS CUSTOMER_NAME,
    e1.COUNTRY,
    e1.CUSTOMER_GROUP AS SEGMENT,
    COALESCE(e1.IS_ACTIVE, FALSE) AS IS_ACTIVE,
    'ECC1' AS SOURCE_SYSTEMS
  FROM ecc1 e1
  WHERE NOT EXISTS (SELECT 1 FROM matched m WHERE m.CUSTOMER_ID_ECC1 = e1.CUSTOMER_ID)
),
ecc2_only AS (
  SELECT
    NULL AS CUSTOMER_ID_ECC1,
    e2.KUNNR AS CUSTOMER_ID_ECC2,
    e2.NAME1 AS CUSTOMER_NAME,
    e2.COUNTRY_CODE AS COUNTRY,
    e2.SEGMENT,
    CASE WHEN UPPER(COALESCE(e2.STATUS, 'I')) = 'A' THEN TRUE ELSE FALSE END AS IS_ACTIVE,
    'ECC2' AS SOURCE_SYSTEMS
  FROM ecc2 e2
  WHERE NOT EXISTS (SELECT 1 FROM matched m WHERE m.CUSTOMER_ID_ECC2 = e2.KUNNR)
)
SELECT 
  ROW_NUMBER() OVER (ORDER BY CUSTOMER_NAME) AS CUSTOMER_KEY,
  CUSTOMER_ID_ECC1, CUSTOMER_ID_ECC2, CUSTOMER_NAME, COUNTRY, SEGMENT, IS_ACTIVE, SOURCE_SYSTEMS 
FROM (
  SELECT * FROM matched
  UNION ALL SELECT * FROM ecc1_only
  UNION ALL SELECT * FROM ecc2_only
);

-- DIM_MATERIAL: Harmonized material master (matches on DESCRIPTION + PLANT)
CREATE OR REPLACE DYNAMIC TABLE DIM_MATERIAL
  TARGET_LAG = '30 minutes'
  WAREHOUSE = ALPINE_ICED_WH
  REFRESH_MODE = AUTO
AS
WITH ecc1 AS (
  SELECT MATERIAL_ID, DESCRIPTION, PLANT, BASE_UOM, PRODUCT_GROUP
  FROM RAW_ECC1.MATERIAL
),
ecc2 AS (
  SELECT MATNR, MAKTX, PLANT, UOM, CATEGORY
  FROM RAW_ECC2.MATERIAL
),
matched AS (
  SELECT
    e1.MATERIAL_ID AS MATERIAL_ID_ECC1,
    e2.MATNR AS MATERIAL_ID_ECC2,
    e1.DESCRIPTION,
    COALESCE(e1.BASE_UOM, e2.UOM) AS BASE_UOM,
    COALESCE(e1.PRODUCT_GROUP, e2.CATEGORY) AS PRODUCT_GROUP
  FROM ecc1 e1
  JOIN ecc2 e2
    ON UPPER(TRIM(e1.DESCRIPTION)) = UPPER(TRIM(e2.MAKTX))
   AND UPPER(TRIM(e1.PLANT)) = UPPER(TRIM(e2.PLANT))
),
ecc1_only AS (
  SELECT
    e1.MATERIAL_ID AS MATERIAL_ID_ECC1,
    NULL AS MATERIAL_ID_ECC2,
    e1.DESCRIPTION,
    e1.BASE_UOM,
    e1.PRODUCT_GROUP
  FROM ecc1 e1
  WHERE NOT EXISTS (SELECT 1 FROM matched m WHERE m.MATERIAL_ID_ECC1 = e1.MATERIAL_ID)
),
ecc2_only AS (
  SELECT
    NULL AS MATERIAL_ID_ECC1,
    e2.MATNR AS MATERIAL_ID_ECC2,
    e2.MAKTX AS DESCRIPTION,
    e2.UOM AS BASE_UOM,
    e2.CATEGORY AS PRODUCT_GROUP
  FROM ecc2 e2
  WHERE NOT EXISTS (SELECT 1 FROM matched m WHERE m.MATERIAL_ID_ECC2 = e2.MATNR)
)
SELECT 
  ROW_NUMBER() OVER (ORDER BY DESCRIPTION) AS MATERIAL_KEY,
  MATERIAL_ID_ECC1, MATERIAL_ID_ECC2, DESCRIPTION, BASE_UOM, PRODUCT_GROUP
FROM (
  SELECT * FROM matched
  UNION ALL SELECT * FROM ecc1_only
  UNION ALL SELECT * FROM ecc2_only
);

-- FACT_SALES: Harmonized sales facts (auto-joins to dimension dynamic tables)
CREATE OR REPLACE DYNAMIC TABLE FACT_SALES
  TARGET_LAG = '1 hour'
  WAREHOUSE = ALPINE_ICED_WH
  REFRESH_MODE = AUTO
AS
-- ECC1 Sales Orders
SELECT
  ROW_NUMBER() OVER (ORDER BY so.SO_ID, so.SO_ITEM) AS SALES_KEY,
  dc.CUSTOMER_KEY,
  dm.MATERIAL_KEY,
  'ECC1' AS SOURCE_SYSTEM,
  so.SO_ID AS SOURCE_DOC_ID,
  so.SO_ITEM AS SOURCE_DOC_ITEM,
  so.ORDER_DATE,
  so.QTY,
  so.NET_AMOUNT_EUR AS AMOUNT_EUR,
  so.COUNTRY
FROM RAW_ECC1.SALES_ORDER so
JOIN INTEGRATION.DIM_CUSTOMER dc ON so.CUSTOMER_ID = dc.CUSTOMER_ID_ECC1
JOIN INTEGRATION.DIM_MATERIAL dm ON so.MATERIAL_ID = dm.MATERIAL_ID_ECC1
UNION ALL

-- ECC2 Sales Orders (with currency conversion)
SELECT
  ROW_NUMBER() OVER (ORDER BY so.VBELN, so.POSNR) + 100000 AS SALES_KEY,
  dc.CUSTOMER_KEY,
  dm.MATERIAL_KEY,
  'ECC2' AS SOURCE_SYSTEM,
  so.VBELN AS SOURCE_DOC_ID,
  so.POSNR AS SOURCE_DOC_ITEM,
  so.DOC_DATE AS ORDER_DATE,
  so.QTY,
  CASE 
    WHEN so.CURRENCY = 'GBP' THEN so.AMOUNT_LOCAL * 1.15
    ELSE so.AMOUNT_LOCAL
  END AS AMOUNT_EUR,
  so.COUNTRY_CODE AS COUNTRY
FROM RAW_ECC2.SALES_ORDER so
JOIN INTEGRATION.DIM_CUSTOMER dc ON so.KUNNR = dc.CUSTOMER_ID_ECC2
JOIN INTEGRATION.DIM_MATERIAL dm ON so.MATNR = dm.MATERIAL_ID_ECC2;

-- ----------------------------------------------------------------------------
-- Customer Master Data Quality (MDQ) View
-- ----------------------------------------------------------------------------
-- Duplicate detection logic:
--   IS_POTENTIAL_DUPLICATE = TRUE when another customer exists in the same
--   COUNTRY with matching first 5 characters of CUSTOMER_NAME (case-insensitive).
--   This is a simple heuristic; production systems would use fuzzy matching.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_CUSTOMER_MDQ AS
SELECT
  c.CUSTOMER_KEY,
  c.CUSTOMER_NAME,
  c.COUNTRY,
  c.SEGMENT,
  c.SOURCE_SYSTEMS,
  CASE
    WHEN EXISTS (
      SELECT 1
      FROM INTEGRATION.DIM_CUSTOMER other
      WHERE other.CUSTOMER_KEY != c.CUSTOMER_KEY
        AND other.COUNTRY = c.COUNTRY
        AND LEFT(UPPER(other.CUSTOMER_NAME), 5) = LEFT(UPPER(c.CUSTOMER_NAME), 5)
    ) THEN TRUE
    ELSE FALSE
  END AS IS_POTENTIAL_DUPLICATE,
  CASE
    WHEN c.SEGMENT IS NULL OR TRIM(c.SEGMENT) = '' THEN TRUE
    ELSE FALSE
  END AS MISSING_SEGMENT
FROM INTEGRATION.DIM_CUSTOMER c;

-- Note: DIM_CUSTOMER is now a Dynamic Table, so this view auto-updates when dimensions refresh

-- ----------------------------------------------------------------------------
-- SECTION 8: Consumption Layer Dynamic Tables
-- ----------------------------------------------------------------------------
-- The CONSUMPTION layer sits on top of INTEGRATION dynamic tables.
-- Complete DAG: RAW → INTEGRATION (DT) → CONSUMPTION (DT) → BI Tools
-- When you insert into RAW_ECC1.SALES_ORDER, the entire pipeline auto-refreshes!
-- ----------------------------------------------------------------------------
USE SCHEMA CONSUMPTION;
-- Base sales overview dynamic table - refreshes when upstream INTEGRATION tables change
CREATE OR REPLACE DYNAMIC TABLE DT_SALES_OVERVIEW
  TARGET_LAG = '1 hour'
  WAREHOUSE = ALPINE_ICED_WH
  REFRESH_MODE = AUTO
AS
SELECT
  fs.ORDER_DATE,
  fs.COUNTRY,
  dc.CUSTOMER_NAME,
  dc.SEGMENT,
  dm.DESCRIPTION,
  dm.PRODUCT_GROUP,
  fs.QTY,
  fs.AMOUNT_EUR,
  fs.SOURCE_SYSTEM,
  fs.SOURCE_DOC_ID,
  fs.SOURCE_DOC_ITEM
FROM INTEGRATION.FACT_SALES fs
JOIN INTEGRATION.DIM_CUSTOMER dc
  ON fs.CUSTOMER_KEY = dc.CUSTOMER_KEY
JOIN INTEGRATION.DIM_MATERIAL dm
  ON fs.MATERIAL_KEY = dm.MATERIAL_KEY;

-- Aggregated sales by country and product - downstream from DT_SALES_OVERVIEW
CREATE OR REPLACE DYNAMIC TABLE DT_SALES_BY_COUNTRY_PRODUCT
  TARGET_LAG = '2 hours'
  WAREHOUSE = ALPINE_ICED_WH
  REFRESH_MODE = AUTO
AS
SELECT
  COUNTRY,
  PRODUCT_GROUP,
  YEAR(ORDER_DATE) AS ORDER_YEAR,
  SUM(QTY) AS TOTAL_QTY,
  SUM(AMOUNT_EUR) AS TOTAL_AMOUNT_EUR,
  COUNT(DISTINCT SOURCE_DOC_ID || '-' || SOURCE_DOC_ITEM) AS ORDER_LINES
FROM CONSUMPTION.DT_SALES_OVERVIEW
GROUP BY
  COUNTRY,
  PRODUCT_GROUP,
  ORDER_YEAR;

-- ----------------------------------------------------------------------------
-- Sales with Promotion Spend Dynamic Table
-- Joins FACT_SALES to NON_SAP.PROMOTION_SPEND on COUNTRY + PRODUCT_GROUP
-- where ORDER_DATE falls within the promotion period.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE DYNAMIC TABLE DT_SALES_WITH_PROMO
  TARGET_LAG = '1 hour'
  WAREHOUSE = ALPINE_ICED_WH
  REFRESH_MODE = AUTO
AS
SELECT
  fs.ORDER_DATE,
  fs.COUNTRY,
  dm.PRODUCT_GROUP,
  fs.QTY,
  fs.AMOUNT_EUR,
  ps.SPEND_EUR,
  ps.PROMO_ID,
  ps.START_DATE AS PROMO_START_DATE,
  ps.END_DATE AS PROMO_END_DATE,
  fs.SOURCE_SYSTEM
FROM INTEGRATION.FACT_SALES fs
JOIN INTEGRATION.DIM_MATERIAL dm
  ON fs.MATERIAL_KEY = dm.MATERIAL_KEY
LEFT JOIN NON_SAP.PROMOTION_SPEND ps
  ON fs.COUNTRY = ps.COUNTRY
 AND dm.PRODUCT_GROUP = ps.PRODUCT_GROUP
 AND fs.ORDER_DATE BETWEEN ps.START_DATE AND ps.END_DATE;

-- ----------------------------------------------------------------------------
-- Create views on top of dynamic tables for backward compatibility
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_SALES_OVERVIEW AS SELECT * FROM CONSUMPTION.DT_SALES_OVERVIEW;
CREATE OR REPLACE VIEW VW_SALES_BY_COUNTRY_PRODUCT AS SELECT * FROM CONSUMPTION.DT_SALES_BY_COUNTRY_PRODUCT;
CREATE OR REPLACE VIEW VW_SALES_WITH_PROMO AS SELECT * FROM CONSUMPTION.DT_SALES_WITH_PROMO;

-- ============================================================================
-- Customer Group Mapping Table (Business User Maintained via Streamlit)
-- ============================================================================
USE SCHEMA INTEGRATION;

CREATE OR REPLACE TABLE CUSTOMER_GROUP_MAPPING (
    MAPPING_ID NUMBER IDENTITY PRIMARY KEY,
    CUSTOMER_NAME STRING NOT NULL COMMENT 'Customer name (can be pattern with wildcards)',
    COUNTRY STRING COMMENT 'Country code (optional filter)',
    BUSINESS_UNIT STRING COMMENT 'Business unit assignment (e.g., RETAIL, WHOLESALE, FOODSERVICE)',
    CUSTOMER_TIER STRING COMMENT 'Customer tier (e.g., PLATINUM, GOLD, SILVER, BRONZE)',
    ACCOUNT_MANAGER STRING COMMENT 'Assigned account manager',
    PAYMENT_TERMS INT COMMENT 'Payment terms in days (e.g., 30, 60, 90)',
    CREDIT_LIMIT_EUR NUMBER(18,2) COMMENT 'Credit limit in EUR',
    IS_ACTIVE BOOLEAN DEFAULT TRUE COMMENT 'Is this mapping currently active?',
    EFFECTIVE_DATE DATE DEFAULT CURRENT_DATE() COMMENT 'When this mapping becomes effective',
    NOTES STRING COMMENT 'Additional notes or comments',
    UPLOADED_BY STRING DEFAULT CURRENT_USER() COMMENT 'User who uploaded/modified this record',
    UPLOADED_AT TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP() COMMENT 'When this record was uploaded/modified',
    CONSTRAINT unique_customer_country UNIQUE (CUSTOMER_NAME, COUNTRY)
);

-- Add sample data to demonstrate
INSERT INTO CUSTOMER_GROUP_MAPPING 
    (CUSTOMER_NAME, COUNTRY, BUSINESS_UNIT, CUSTOMER_TIER, ACCOUNT_MANAGER, PAYMENT_TERMS, CREDIT_LIMIT_EUR, NOTES)
VALUES
    ('Carrefour%', 'FR', 'RETAIL', 'PLATINUM', 'Jean Dubois', 45, 500000, 'Major retail chain - premium terms'),
    ('Auchan%', 'FR', 'RETAIL', 'PLATINUM', 'Jean Dubois', 45, 450000, 'Major retail chain'),
    ('Tesco%', 'UK', 'RETAIL', 'PLATINUM', 'Sarah Williams', 30, 600000, 'Largest UK retailer'),
    ('Sainsbury%', 'UK', 'RETAIL', 'GOLD', 'Sarah Williams', 30, 400000, 'Major UK retailer'),
    ('Edeka%', 'DE', 'RETAIL', 'GOLD', 'Hans Mueller', 30, 350000, 'German retail group'),
    ('El Corte Inglés%', 'ES', 'RETAIL', 'PLATINUM', 'Carlos Garcia', 45, 500000, 'Spanish department store'),
    ('%Bakery%', NULL, 'FOODSERVICE', 'SILVER', NULL, 60, 50000, 'Small bakeries - standard terms'),
    ('%Patisserie%', NULL, 'FOODSERVICE', 'SILVER', NULL, 60, 50000, 'Small patisseries - standard terms'),
    ('Default_Customer', NULL, 'RETAIL', 'BRONZE', NULL, 30, 25000, 'Default mapping for unmatched customers');

-- Create enriched customer view that includes group mappings
CREATE OR REPLACE VIEW VW_CUSTOMER_WITH_GROUPS AS
SELECT 
    dc.CUSTOMER_KEY,
    dc.CUSTOMER_NAME,
    dc.COUNTRY,
    dc.SEGMENT,
    dc.IS_ACTIVE,
    dc.SOURCE_SYSTEMS,
    -- Apply mapping (using LIKE with wildcards, prioritizing exact matches)
    COALESCE(
        (SELECT BUSINESS_UNIT FROM CUSTOMER_GROUP_MAPPING 
         WHERE dc.CUSTOMER_NAME LIKE CUSTOMER_NAME 
         AND (COUNTRY IS NULL OR COUNTRY = dc.COUNTRY)
         AND IS_ACTIVE = TRUE
         ORDER BY LENGTH(CUSTOMER_NAME) DESC, EFFECTIVE_DATE DESC LIMIT 1),
        'UNASSIGNED'
    ) AS BUSINESS_UNIT,
    COALESCE(
        (SELECT CUSTOMER_TIER FROM CUSTOMER_GROUP_MAPPING 
         WHERE dc.CUSTOMER_NAME LIKE CUSTOMER_NAME 
         AND (COUNTRY IS NULL OR COUNTRY = dc.COUNTRY)
         AND IS_ACTIVE = TRUE
         ORDER BY LENGTH(CUSTOMER_NAME) DESC, EFFECTIVE_DATE DESC LIMIT 1),
        'UNCLASSIFIED'
    ) AS CUSTOMER_TIER,
    (SELECT ACCOUNT_MANAGER FROM CUSTOMER_GROUP_MAPPING 
     WHERE dc.CUSTOMER_NAME LIKE CUSTOMER_NAME 
     AND (COUNTRY IS NULL OR COUNTRY = dc.COUNTRY)
     AND IS_ACTIVE = TRUE
     ORDER BY LENGTH(CUSTOMER_NAME) DESC, EFFECTIVE_DATE DESC LIMIT 1) AS ACCOUNT_MANAGER,
    (SELECT PAYMENT_TERMS FROM CUSTOMER_GROUP_MAPPING 
     WHERE dc.CUSTOMER_NAME LIKE CUSTOMER_NAME 
     AND (COUNTRY IS NULL OR COUNTRY = dc.COUNTRY)
     AND IS_ACTIVE = TRUE
     ORDER BY LENGTH(CUSTOMER_NAME) DESC, EFFECTIVE_DATE DESC LIMIT 1) AS PAYMENT_TERMS,
    (SELECT CREDIT_LIMIT_EUR FROM CUSTOMER_GROUP_MAPPING 
     WHERE dc.CUSTOMER_NAME LIKE CUSTOMER_NAME 
     AND (COUNTRY IS NULL OR COUNTRY = dc.COUNTRY)
     AND IS_ACTIVE = TRUE
     ORDER BY LENGTH(CUSTOMER_NAME) DESC, EFFECTIVE_DATE DESC LIMIT 1) AS CREDIT_LIMIT_EUR
FROM INTEGRATION.DIM_CUSTOMER dc;

COMMENT ON VIEW VW_CUSTOMER_WITH_GROUPS IS 'Enriched customer view with business unit, tier, and account management assignments from CUSTOMER_GROUP_MAPPING table';

-- ============================================================================
-- SETUP COMPLETE
-- ============================================================================
-- Next steps:
-- 1. Run 02_sample_data.sql to load demo data
-- 2. Run 03_data_sharing_setup.sql to configure data sharing (optional)
-- 3. Open the notebook in Snowsight: ALPINE_ICED.PUBLIC.ALPINE_ICED_NOTEBOOK
-- ============================================================================

