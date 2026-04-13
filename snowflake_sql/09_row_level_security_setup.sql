-- ============================================================================
-- Alpine Iced Bakes - Row-Level Security (RLS) Setup
-- ============================================================================
-- This script demonstrates Snowflake's row-level security capabilities by
-- creating regional roles that can only access data for their respective regions.
-- 
-- Business Use Case:
-- - Alpine North manages Northern Europe (UK, NL, DE, SE, NO, DK, PL, IE, FI, CZ)
-- - Alpine South manages Southern Europe (FR, BE, ES, IT, PT, CH, AT, GR)
-- - Each region should only see their own data for compliance and data governance
-- ============================================================================

USE DATABASE ALPINE_ICED;
USE WAREHOUSE ALPINE_ICED_WH;

-- ============================================================================
-- Step 1: Create Regional Roles
-- ============================================================================

-- Drop roles if they exist (for idempotency)
DROP ROLE IF EXISTS ALPINE_NORTH_ROLE;
DROP ROLE IF EXISTS ALPINE_SOUTH_ROLE;
DROP ROLE IF EXISTS ALPINE_GLOBAL_ROLE;

-- Create regional roles
CREATE ROLE ALPINE_NORTH_ROLE COMMENT = 'Regional role for Northern Europe operations';
CREATE ROLE ALPINE_SOUTH_ROLE COMMENT = 'Regional role for Southern Europe operations';
CREATE ROLE ALPINE_GLOBAL_ROLE COMMENT = 'Global role with access to all regions';

-- Grant basic warehouse and database access to all roles
GRANT USAGE ON WAREHOUSE ALPINE_ICED_WH TO ROLE ALPINE_NORTH_ROLE;
GRANT USAGE ON WAREHOUSE ALPINE_ICED_WH TO ROLE ALPINE_SOUTH_ROLE;
GRANT USAGE ON WAREHOUSE ALPINE_ICED_WH TO ROLE ALPINE_GLOBAL_ROLE;

GRANT USAGE ON DATABASE ALPINE_ICED TO ROLE ALPINE_NORTH_ROLE;
GRANT USAGE ON DATABASE ALPINE_ICED TO ROLE ALPINE_SOUTH_ROLE;
GRANT USAGE ON DATABASE ALPINE_ICED TO ROLE ALPINE_GLOBAL_ROLE;

-- Grant schema access
GRANT USAGE ON SCHEMA ALPINE_ICED.RAW_ECC1 TO ROLE ALPINE_NORTH_ROLE;
GRANT USAGE ON SCHEMA ALPINE_ICED.RAW_ECC1 TO ROLE ALPINE_SOUTH_ROLE;
GRANT USAGE ON SCHEMA ALPINE_ICED.RAW_ECC1 TO ROLE ALPINE_GLOBAL_ROLE;

GRANT USAGE ON SCHEMA ALPINE_ICED.RAW_ECC2 TO ROLE ALPINE_NORTH_ROLE;
GRANT USAGE ON SCHEMA ALPINE_ICED.RAW_ECC2 TO ROLE ALPINE_SOUTH_ROLE;
GRANT USAGE ON SCHEMA ALPINE_ICED.RAW_ECC2 TO ROLE ALPINE_GLOBAL_ROLE;

GRANT USAGE ON SCHEMA ALPINE_ICED.INTEGRATION TO ROLE ALPINE_NORTH_ROLE;
GRANT USAGE ON SCHEMA ALPINE_ICED.INTEGRATION TO ROLE ALPINE_SOUTH_ROLE;
GRANT USAGE ON SCHEMA ALPINE_ICED.INTEGRATION TO ROLE ALPINE_GLOBAL_ROLE;

GRANT USAGE ON SCHEMA ALPINE_ICED.CONSUMPTION TO ROLE ALPINE_NORTH_ROLE;
GRANT USAGE ON SCHEMA ALPINE_ICED.CONSUMPTION TO ROLE ALPINE_SOUTH_ROLE;
GRANT USAGE ON SCHEMA ALPINE_ICED.CONSUMPTION TO ROLE ALPINE_GLOBAL_ROLE;

GRANT USAGE ON SCHEMA ALPINE_ICED.NON_SAP TO ROLE ALPINE_NORTH_ROLE;
GRANT USAGE ON SCHEMA ALPINE_ICED.NON_SAP TO ROLE ALPINE_SOUTH_ROLE;
GRANT USAGE ON SCHEMA ALPINE_ICED.NON_SAP TO ROLE ALPINE_GLOBAL_ROLE;

-- ============================================================================
-- Step 2: Create Region Mapping Table
-- ============================================================================
USE SCHEMA INTEGRATION;

CREATE OR REPLACE TABLE COUNTRY_REGION_MAPPING (
    COUNTRY STRING PRIMARY KEY,
    REGION STRING NOT NULL,
    REGION_MANAGER STRING,
    NOTES STRING
) COMMENT = 'Mapping of countries to business regions for row-level security';

-- Insert region mappings
INSERT INTO COUNTRY_REGION_MAPPING (COUNTRY, REGION, REGION_MANAGER, NOTES) VALUES
    -- Northern Europe (ECC2 primarily)
    ('UK', 'NORTH', 'Sarah Williams', 'United Kingdom'),
    ('NL', 'NORTH', 'Pieter van Berg', 'Netherlands'),
    ('DE', 'NORTH', 'Hans Mueller', 'Germany - shared across both regions'),
    ('SE', 'NORTH', 'Anders Svensson', 'Sweden'),
    ('NO', 'NORTH', 'Erik Johansen', 'Norway'),
    ('DK', 'NORTH', 'Lars Nielsen', 'Denmark'),
    ('PL', 'NORTH', 'Piotr Kowalski', 'Poland'),
    ('IE', 'NORTH', 'Liam Murphy', 'Ireland'),
    ('FI', 'NORTH', 'Mika Virtanen', 'Finland'),
    ('CZ', 'NORTH', 'Jan Novak', 'Czech Republic'),
    
    -- Southern Europe (ECC1 primarily)
    ('FR', 'SOUTH', 'Jean Dubois', 'France'),
    ('BE', 'SOUTH', 'Marie Laurent', 'Belgium'),
    ('ES', 'SOUTH', 'Carlos Garcia', 'Spain'),
    ('IT', 'SOUTH', 'Marco Rossi', 'Italy'),
    ('PT', 'SOUTH', 'João Silva', 'Portugal'),
    ('CH', 'SOUTH', 'Klaus Schmidt', 'Switzerland'),
    ('AT', 'SOUTH', 'Franz Huber', 'Austria'),
    ('GR', 'SOUTH', 'Nikos Papadopoulos', 'Greece');

-- ============================================================================
-- Step 3: Create Row Access Policy for FACT_SALES
-- ============================================================================

-- Create row access policy
CREATE OR REPLACE ROW ACCESS POLICY INTEGRATION.REGIONAL_ACCESS_POLICY
AS (country_code STRING) RETURNS BOOLEAN ->
  CASE
    -- Global role can see everything
    WHEN IS_ROLE_IN_SESSION('ALPINE_GLOBAL_ROLE') THEN TRUE
    
    -- North role can only see Northern Europe countries
    WHEN IS_ROLE_IN_SESSION('ALPINE_NORTH_ROLE') AND 
         country_code IN (
           SELECT COUNTRY FROM INTEGRATION.COUNTRY_REGION_MAPPING WHERE REGION = 'NORTH'
         ) THEN TRUE
    
    -- South role can only see Southern Europe countries
    WHEN IS_ROLE_IN_SESSION('ALPINE_SOUTH_ROLE') AND 
         country_code IN (
           SELECT COUNTRY FROM INTEGRATION.COUNTRY_REGION_MAPPING WHERE REGION = 'SOUTH'
         ) THEN TRUE
    
    -- Default: deny access
    ELSE FALSE
  END
COMMENT = 'Regional row-level security policy for Alpine Iced Bakes';

-- Apply the policy to FACT_SALES
ALTER DYNAMIC TABLE INTEGRATION.FACT_SALES 
  ADD ROW ACCESS POLICY REGIONAL_ACCESS_POLICY ON (COUNTRY);

-- ============================================================================
-- Step 4: Create Row Access Policy for DIM_CUSTOMER
-- ============================================================================

CREATE OR REPLACE ROW ACCESS POLICY INTEGRATION.CUSTOMER_REGIONAL_ACCESS_POLICY
AS (country_code STRING) RETURNS BOOLEAN ->
  CASE
    WHEN IS_ROLE_IN_SESSION('ALPINE_GLOBAL_ROLE') THEN TRUE
    WHEN IS_ROLE_IN_SESSION('ALPINE_NORTH_ROLE') AND 
         country_code IN (
           SELECT COUNTRY FROM INTEGRATION.COUNTRY_REGION_MAPPING WHERE REGION = 'NORTH'
         ) THEN TRUE
    WHEN IS_ROLE_IN_SESSION('ALPINE_SOUTH_ROLE') AND 
         country_code IN (
           SELECT COUNTRY FROM INTEGRATION.COUNTRY_REGION_MAPPING WHERE REGION = 'SOUTH'
         ) THEN TRUE
    ELSE FALSE
  END
COMMENT = 'Regional row-level security policy for customer data';

-- Apply the policy to DIM_CUSTOMER
ALTER DYNAMIC TABLE INTEGRATION.DIM_CUSTOMER 
  ADD ROW ACCESS POLICY CUSTOMER_REGIONAL_ACCESS_POLICY ON (COUNTRY);

-- ============================================================================
-- Step 5: Create Row Access Policy for RAW Tables
-- ============================================================================

-- Policy for RAW_ECC1 tables
CREATE OR REPLACE ROW ACCESS POLICY RAW_ECC1.RAW_REGIONAL_ACCESS_POLICY
AS (country_code STRING) RETURNS BOOLEAN ->
  CASE
    WHEN IS_ROLE_IN_SESSION('ALPINE_GLOBAL_ROLE') THEN TRUE
    WHEN IS_ROLE_IN_SESSION('ALPINE_NORTH_ROLE') AND 
         country_code IN (
           SELECT COUNTRY FROM INTEGRATION.COUNTRY_REGION_MAPPING WHERE REGION = 'NORTH'
         ) THEN TRUE
    WHEN IS_ROLE_IN_SESSION('ALPINE_SOUTH_ROLE') AND 
         country_code IN (
           SELECT COUNTRY FROM INTEGRATION.COUNTRY_REGION_MAPPING WHERE REGION = 'SOUTH'
         ) THEN TRUE
    ELSE FALSE
  END
COMMENT = 'Regional row-level security policy for RAW_ECC1';

-- Apply to RAW_ECC1 tables
ALTER TABLE RAW_ECC1.CUSTOMER ADD ROW ACCESS POLICY RAW_ECC1.RAW_REGIONAL_ACCESS_POLICY ON (COUNTRY);
ALTER TABLE RAW_ECC1.SALES_ORDER ADD ROW ACCESS POLICY RAW_ECC1.RAW_REGIONAL_ACCESS_POLICY ON (COUNTRY);

-- Policy for RAW_ECC2 tables (using COUNTRY_CODE column)
CREATE OR REPLACE ROW ACCESS POLICY RAW_ECC2.RAW_REGIONAL_ACCESS_POLICY
AS (country_code STRING) RETURNS BOOLEAN ->
  CASE
    WHEN IS_ROLE_IN_SESSION('ALPINE_GLOBAL_ROLE') THEN TRUE
    WHEN IS_ROLE_IN_SESSION('ALPINE_NORTH_ROLE') AND 
         country_code IN (
           SELECT COUNTRY FROM INTEGRATION.COUNTRY_REGION_MAPPING WHERE REGION = 'NORTH'
         ) THEN TRUE
    WHEN IS_ROLE_IN_SESSION('ALPINE_SOUTH_ROLE') AND 
         country_code IN (
           SELECT COUNTRY FROM INTEGRATION.COUNTRY_REGION_MAPPING WHERE REGION = 'SOUTH'
         ) THEN TRUE
    ELSE FALSE
  END
COMMENT = 'Regional row-level security policy for RAW_ECC2';

-- Apply to RAW_ECC2 tables
ALTER TABLE RAW_ECC2.CUSTOMER ADD ROW ACCESS POLICY RAW_ECC2.RAW_REGIONAL_ACCESS_POLICY ON (COUNTRY_CODE);
ALTER TABLE RAW_ECC2.SALES_ORDER ADD ROW ACCESS POLICY RAW_ECC2.RAW_REGIONAL_ACCESS_POLICY ON (COUNTRY_CODE);

-- ============================================================================
-- Step 6: Create Row Access Policy for Promotion Data
-- ============================================================================

CREATE OR REPLACE ROW ACCESS POLICY NON_SAP.PROMO_REGIONAL_ACCESS_POLICY
AS (country_code STRING) RETURNS BOOLEAN ->
  CASE
    WHEN IS_ROLE_IN_SESSION('ALPINE_GLOBAL_ROLE') THEN TRUE
    WHEN IS_ROLE_IN_SESSION('ALPINE_NORTH_ROLE') AND 
         country_code IN (
           SELECT COUNTRY FROM INTEGRATION.COUNTRY_REGION_MAPPING WHERE REGION = 'NORTH'
         ) THEN TRUE
    WHEN IS_ROLE_IN_SESSION('ALPINE_SOUTH_ROLE') AND 
         country_code IN (
           SELECT COUNTRY FROM INTEGRATION.COUNTRY_REGION_MAPPING WHERE REGION = 'SOUTH'
         ) THEN TRUE
    ELSE FALSE
  END
COMMENT = 'Regional row-level security policy for promotion data';

ALTER TABLE NON_SAP.PROMOTION_SPEND 
  ADD ROW ACCESS POLICY NON_SAP.PROMO_REGIONAL_ACCESS_POLICY ON (COUNTRY);

-- ============================================================================
-- Step 7: Grant SELECT privileges to regional roles
-- ============================================================================

-- Grant SELECT on all tables to regional roles
-- RAW_ECC1
GRANT SELECT ON ALL TABLES IN SCHEMA RAW_ECC1 TO ROLE ALPINE_NORTH_ROLE;
GRANT SELECT ON ALL TABLES IN SCHEMA RAW_ECC1 TO ROLE ALPINE_SOUTH_ROLE;
GRANT SELECT ON ALL TABLES IN SCHEMA RAW_ECC1 TO ROLE ALPINE_GLOBAL_ROLE;

-- RAW_ECC2
GRANT SELECT ON ALL TABLES IN SCHEMA RAW_ECC2 TO ROLE ALPINE_NORTH_ROLE;
GRANT SELECT ON ALL TABLES IN SCHEMA RAW_ECC2 TO ROLE ALPINE_SOUTH_ROLE;
GRANT SELECT ON ALL TABLES IN SCHEMA RAW_ECC2 TO ROLE ALPINE_GLOBAL_ROLE;

-- INTEGRATION
GRANT SELECT ON ALL TABLES IN SCHEMA INTEGRATION TO ROLE ALPINE_NORTH_ROLE;
GRANT SELECT ON ALL TABLES IN SCHEMA INTEGRATION TO ROLE ALPINE_SOUTH_ROLE;
GRANT SELECT ON ALL TABLES IN SCHEMA INTEGRATION TO ROLE ALPINE_GLOBAL_ROLE;

GRANT SELECT ON ALL DYNAMIC TABLES IN SCHEMA INTEGRATION TO ROLE ALPINE_NORTH_ROLE;
GRANT SELECT ON ALL DYNAMIC TABLES IN SCHEMA INTEGRATION TO ROLE ALPINE_SOUTH_ROLE;
GRANT SELECT ON ALL DYNAMIC TABLES IN SCHEMA INTEGRATION TO ROLE ALPINE_GLOBAL_ROLE;

GRANT SELECT ON ALL VIEWS IN SCHEMA INTEGRATION TO ROLE ALPINE_NORTH_ROLE;
GRANT SELECT ON ALL VIEWS IN SCHEMA INTEGRATION TO ROLE ALPINE_SOUTH_ROLE;
GRANT SELECT ON ALL VIEWS IN SCHEMA INTEGRATION TO ROLE ALPINE_GLOBAL_ROLE;

-- CONSUMPTION
GRANT SELECT ON ALL DYNAMIC TABLES IN SCHEMA CONSUMPTION TO ROLE ALPINE_NORTH_ROLE;
GRANT SELECT ON ALL DYNAMIC TABLES IN SCHEMA CONSUMPTION TO ROLE ALPINE_SOUTH_ROLE;
GRANT SELECT ON ALL DYNAMIC TABLES IN SCHEMA CONSUMPTION TO ROLE ALPINE_GLOBAL_ROLE;

GRANT SELECT ON ALL VIEWS IN SCHEMA CONSUMPTION TO ROLE ALPINE_NORTH_ROLE;
GRANT SELECT ON ALL VIEWS IN SCHEMA CONSUMPTION TO ROLE ALPINE_SOUTH_ROLE;
GRANT SELECT ON ALL VIEWS IN SCHEMA CONSUMPTION TO ROLE ALPINE_GLOBAL_ROLE;

-- NON_SAP
GRANT SELECT ON ALL TABLES IN SCHEMA NON_SAP TO ROLE ALPINE_NORTH_ROLE;
GRANT SELECT ON ALL TABLES IN SCHEMA NON_SAP TO ROLE ALPINE_SOUTH_ROLE;
GRANT SELECT ON ALL TABLES IN SCHEMA NON_SAP TO ROLE ALPINE_GLOBAL_ROLE;

-- ============================================================================
-- Step 8: Grant roles to users (EXAMPLE - modify for your users)
-- ============================================================================

-- Example: Grant roles to current user for testing
-- UNCOMMENT and modify these lines with actual usernames:

-- GRANT ROLE ALPINE_NORTH_ROLE TO USER <northern_europe_user>;
-- GRANT ROLE ALPINE_SOUTH_ROLE TO USER <southern_europe_user>;
-- GRANT ROLE ALPINE_GLOBAL_ROLE TO USER <global_admin_user>;

-- For testing purposes, grant to current user:
GRANT ROLE ALPINE_NORTH_ROLE TO ROLE ACCOUNTADMIN;
GRANT ROLE ALPINE_SOUTH_ROLE TO ROLE ACCOUNTADMIN;
GRANT ROLE ALPINE_GLOBAL_ROLE TO ROLE ACCOUNTADMIN;

-- ============================================================================
-- Step 9: Verification Queries
-- ============================================================================

-- Show all row access policies
SHOW ROW ACCESS POLICIES IN DATABASE ALPINE_ICED;

-- Describe policies
DESC ROW ACCESS POLICY INTEGRATION.REGIONAL_ACCESS_POLICY;

-- Show which tables have policies applied
SELECT 
    POLICY_DB,
    POLICY_SCHEMA,
    POLICY_NAME,
    REF_DATABASE_NAME,
    REF_SCHEMA_NAME,
    REF_ENTITY_NAME,
    REF_ENTITY_DOMAIN,
    POLICY_STATUS
FROM SNOWFLAKE.ACCOUNT_USAGE.POLICY_REFERENCES
WHERE REF_DATABASE_NAME = 'ALPINE_ICED'
    AND POLICY_KIND = 'ROW_ACCESS_POLICY'
ORDER BY REF_SCHEMA_NAME, REF_ENTITY_NAME;

-- ============================================================================
-- Step 10: Test Queries (Run these after switching roles)
-- ============================================================================

-- TEST 1: View as Global Role (should see all countries)
USE ROLE ALPINE_GLOBAL_ROLE;
SELECT COUNTRY, COUNT(*) AS customer_count
FROM INTEGRATION.DIM_CUSTOMER
GROUP BY COUNTRY
ORDER BY COUNTRY;

SELECT COUNTRY, COUNT(*) AS order_count, SUM(AMOUNT_EUR) AS total_sales
FROM INTEGRATION.FACT_SALES
GROUP BY COUNTRY
ORDER BY COUNTRY;

-- TEST 2: View as North Role (should only see Northern Europe)
USE ROLE ALPINE_NORTH_ROLE;
SELECT COUNTRY, COUNT(*) AS customer_count
FROM INTEGRATION.DIM_CUSTOMER
GROUP BY COUNTRY
ORDER BY COUNTRY;
-- Expected: UK, NL, DE, SE, NO, DK, PL, IE, FI, CZ

SELECT COUNTRY, COUNT(*) AS order_count, SUM(AMOUNT_EUR) AS total_sales
FROM INTEGRATION.FACT_SALES
GROUP BY COUNTRY
ORDER BY COUNTRY;

-- TEST 3: View as South Role (should only see Southern Europe)
USE ROLE ALPINE_SOUTH_ROLE;
SELECT COUNTRY, COUNT(*) AS customer_count
FROM INTEGRATION.DIM_CUSTOMER
GROUP BY COUNTRY
ORDER BY COUNTRY;
-- Expected: FR, BE, ES, IT, PT, CH, AT, GR

SELECT COUNTRY, COUNT(*) AS order_count, SUM(AMOUNT_EUR) AS total_sales
FROM INTEGRATION.FACT_SALES
GROUP BY COUNTRY
ORDER BY COUNTRY;

-- TEST 4: Verify consumption views also respect RLS
USE ROLE ALPINE_NORTH_ROLE;
SELECT COUNTRY, SUM(AMOUNT_EUR) AS total_sales
FROM CONSUMPTION.DT_SALES_OVERVIEW
GROUP BY COUNTRY
ORDER BY COUNTRY;

USE ROLE ALPINE_SOUTH_ROLE;
SELECT COUNTRY, SUM(AMOUNT_EUR) AS total_sales
FROM CONSUMPTION.DT_SALES_OVERVIEW
GROUP BY COUNTRY
ORDER BY COUNTRY;

-- ============================================================================
-- Step 11: Create Regional Summary Views (Optional)
-- ============================================================================
USE SCHEMA CONSUMPTION;

-- Create views that show region-specific metrics
CREATE OR REPLACE VIEW VW_REGIONAL_PERFORMANCE AS
SELECT 
    crm.REGION,
    crm.REGION_MANAGER,
    COUNT(DISTINCT dc.CUSTOMER_KEY) AS customer_count,
    COUNT(DISTINCT fs.SALES_KEY) AS order_count,
    SUM(fs.AMOUNT_EUR) AS total_sales_eur,
    ROUND(AVG(fs.AMOUNT_EUR), 2) AS avg_order_value,
    COUNT(DISTINCT dc.COUNTRY) AS countries_in_region
FROM INTEGRATION.FACT_SALES fs
JOIN INTEGRATION.DIM_CUSTOMER dc ON fs.CUSTOMER_KEY = dc.CUSTOMER_KEY
JOIN INTEGRATION.COUNTRY_REGION_MAPPING crm ON fs.COUNTRY = crm.COUNTRY
GROUP BY 1, 2
ORDER BY 3 DESC;

-- Grant access to view
GRANT SELECT ON VW_REGIONAL_PERFORMANCE TO ROLE ALPINE_NORTH_ROLE;
GRANT SELECT ON VW_REGIONAL_PERFORMANCE TO ROLE ALPINE_SOUTH_ROLE;
GRANT SELECT ON VW_REGIONAL_PERFORMANCE TO ROLE ALPINE_GLOBAL_ROLE;

-- View regional performance (will be filtered by RLS)
SELECT * FROM CONSUMPTION.VW_REGIONAL_PERFORMANCE;

-- ============================================================================
-- Step 12: Management Queries
-- ============================================================================

-- To remove a row access policy (if needed):
-- ALTER TABLE INTEGRATION.FACT_SALES DROP ROW ACCESS POLICY REGIONAL_ACCESS_POLICY;
-- ALTER DYNAMIC TABLE INTEGRATION.DIM_CUSTOMER DROP ROW ACCESS POLICY CUSTOMER_REGIONAL_ACCESS_POLICY;

-- To modify the policy, drop and recreate it
-- To see which users have which roles:
-- SHOW GRANTS TO ROLE ALPINE_NORTH_ROLE;
-- SHOW GRANTS TO ROLE ALPINE_SOUTH_ROLE;

-- To see current role:
-- SELECT CURRENT_ROLE();

-- ============================================================================
-- SETUP COMPLETE
-- ============================================================================
-- Row-level security is now active!
-- 
-- Key Points:
-- 1. ALPINE_NORTH_ROLE can only see: UK, NL, DE, SE, NO, DK, PL, IE, FI, CZ
-- 2. ALPINE_SOUTH_ROLE can only see: FR, BE, ES, IT, PT, CH, AT, GR
-- 3. ALPINE_GLOBAL_ROLE can see all countries
-- 4. Policies applied to: FACT_SALES, DIM_CUSTOMER, RAW tables, PROMOTION_SPEND
-- 5. All consumption views automatically inherit RLS from underlying tables
-- 
-- Next Steps:
-- 1. Assign regional roles to actual users
-- 2. Test with different roles using USE ROLE commands
-- 3. Monitor access with QUERY_HISTORY and ACCESS_HISTORY views
-- ============================================================================


