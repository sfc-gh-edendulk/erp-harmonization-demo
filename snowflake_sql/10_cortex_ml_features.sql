USE ROLE ALPINE_ICED_ROLE;
USE WAREHOUSE ALPINE_ICED_WH;
USE DATABASE ALPINE_ICED;
USE SCHEMA INTEGRATION;

-- ============================================================================
-- Cortex ML Features for Multi-ERP Harmonization
-- ============================================================================
-- Run AFTER: 01c_four_erp_integration.sql
--
-- Features:
--   1. Cortex Embed + Vector: cross-ERP customer matching via embeddings
--   2. AI_CLASSIFY: auto-categorize customers with missing segments
--   3. AI_TRANSLATE: normalize cross-language customer/product names
--   4. Anomaly Detection: flag unusual sales patterns
-- ============================================================================

-- ============================================================================
-- 1. CORTEX EMBED + VECTOR: Cross-ERP Customer Matching
-- ============================================================================
-- Generates vector embeddings for all customers across 4 ERPs and computes
-- pairwise similarity to suggest matches that exact-string logic would miss.
-- ============================================================================

CREATE OR REPLACE VIEW VW_CORTEX_CROSS_ERP_MATCHES AS
WITH all_customers AS (
  SELECT
    CUSTOMER_KEY,
    CUSTOMER_NAME,
    COALESCE(CITY, '') AS CITY,
    COUNTRY,
    SOURCE_SYSTEMS,
    CUSTOMER_NAME || ' ' || COALESCE(CITY, '') || ' ' || COUNTRY AS MATCH_TEXT
  FROM INTEGRATION.DIM_CUSTOMER
),
embeddings AS (
  SELECT
    CUSTOMER_KEY,
    CUSTOMER_NAME,
    CITY,
    COUNTRY,
    SOURCE_SYSTEMS,
    MATCH_TEXT,
    SNOWFLAKE.CORTEX.EMBED_TEXT_768('e5-base-v2', MATCH_TEXT) AS EMBEDDING
  FROM all_customers
),
cross_matches AS (
  SELECT
    a.CUSTOMER_KEY AS CUSTOMER_KEY_A,
    a.CUSTOMER_NAME AS NAME_A,
    a.COUNTRY AS COUNTRY_A,
    a.SOURCE_SYSTEMS AS SOURCE_A,
    b.CUSTOMER_KEY AS CUSTOMER_KEY_B,
    b.CUSTOMER_NAME AS NAME_B,
    b.COUNTRY AS COUNTRY_B,
    b.SOURCE_SYSTEMS AS SOURCE_B,
    ROUND(VECTOR_COSINE_SIMILARITY(a.EMBEDDING, b.EMBEDDING), 4) AS SIMILARITY_SCORE
  FROM embeddings a
  JOIN embeddings b
    ON a.CUSTOMER_KEY < b.CUSTOMER_KEY
    AND a.SOURCE_SYSTEMS != b.SOURCE_SYSTEMS
  WHERE VECTOR_COSINE_SIMILARITY(a.EMBEDDING, b.EMBEDDING) > 0.70
)
SELECT
  CUSTOMER_KEY_A,
  NAME_A,
  COUNTRY_A,
  SOURCE_A,
  CUSTOMER_KEY_B,
  NAME_B,
  COUNTRY_B,
  SOURCE_B,
  SIMILARITY_SCORE,
  CASE
    WHEN SIMILARITY_SCORE >= 0.92 THEN 'HIGH'
    WHEN SIMILARITY_SCORE >= 0.80 THEN 'MEDIUM'
    ELSE 'LOW'
  END AS CONFIDENCE,
  CASE
    WHEN SIMILARITY_SCORE >= 0.92 THEN 'Auto-match candidate'
    WHEN SIMILARITY_SCORE >= 0.80 THEN 'Manual review recommended'
    ELSE 'Low confidence - investigate'
  END AS RECOMMENDATION
FROM cross_matches
ORDER BY SIMILARITY_SCORE DESC;

-- Summary view for match dashboard
CREATE OR REPLACE VIEW VW_CROSS_ERP_MATCH_SUMMARY AS
SELECT
  SOURCE_A || ' <-> ' || SOURCE_B AS SYSTEM_PAIR,
  CONFIDENCE,
  COUNT(*) AS MATCH_COUNT,
  ROUND(AVG(SIMILARITY_SCORE), 3) AS AVG_SIMILARITY
FROM INTEGRATION.VW_CORTEX_CROSS_ERP_MATCHES
GROUP BY 1, 2
ORDER BY 1, 2;

-- ============================================================================
-- 2. AI_CLASSIFY: Auto-Categorize Customers with Missing Segments
-- ============================================================================
-- Uses Cortex AI to predict the segment for customers where SEGMENT is NULL
-- or empty. This addresses a real data quality gap in multi-ERP environments
-- where classification taxonomies differ across systems.
-- ============================================================================

CREATE OR REPLACE VIEW VW_AI_SEGMENT_SUGGESTIONS AS
SELECT
  CUSTOMER_KEY,
  CUSTOMER_NAME,
  CITY,
  COUNTRY,
  SOURCE_SYSTEMS,
  SEGMENT AS CURRENT_SEGMENT,
  SNOWFLAKE.CORTEX.CLASSIFY_TEXT(
    CUSTOMER_NAME || ' in ' || COALESCE(CITY, '') || ', ' || COUNTRY,
    ARRAY_CONSTRUCT('RETAIL', 'WHOLESALE', 'HORECA', 'ONLINE', 'TRAVEL', 'FOODSERVICE')
  ):label::STRING AS PREDICTED_SEGMENT,
  ROUND(SNOWFLAKE.CORTEX.CLASSIFY_TEXT(
    CUSTOMER_NAME || ' in ' || COALESCE(CITY, '') || ', ' || COUNTRY,
    ARRAY_CONSTRUCT('RETAIL', 'WHOLESALE', 'HORECA', 'ONLINE', 'TRAVEL', 'FOODSERVICE')
  ):score::FLOAT, 3) AS PREDICTION_CONFIDENCE,
  CASE
    WHEN SEGMENT IS NULL OR TRIM(SEGMENT) = '' THEN 'MISSING - Needs Classification'
    ELSE 'Has Segment - Validate'
  END AS ACTION_REQUIRED
FROM INTEGRATION.DIM_CUSTOMER
WHERE SEGMENT IS NULL OR TRIM(SEGMENT) = '';

-- ============================================================================
-- 3. AI_TRANSLATE: Cross-Language Name Normalization
-- ============================================================================
-- Translates customer and product names to English for better cross-system
-- matching. Particularly valuable for D365 APAC data with Japanese/Korean names.
-- ============================================================================

CREATE OR REPLACE VIEW VW_TRANSLATED_CUSTOMERS AS
SELECT
  CUSTOMER_KEY,
  CUSTOMER_NAME AS ORIGINAL_NAME,
  COUNTRY,
  SOURCE_SYSTEMS,
  CASE
    WHEN COUNTRY IN ('JP') THEN
      SNOWFLAKE.CORTEX.TRANSLATE(CUSTOMER_NAME, 'ja', 'en')
    WHEN COUNTRY IN ('KR') THEN
      SNOWFLAKE.CORTEX.TRANSLATE(CUSTOMER_NAME, 'ko', 'en')
    WHEN COUNTRY IN ('DE', 'AT', 'CH') THEN
      SNOWFLAKE.CORTEX.TRANSLATE(CUSTOMER_NAME, 'de', 'en')
    WHEN COUNTRY IN ('FR', 'BE') THEN
      SNOWFLAKE.CORTEX.TRANSLATE(CUSTOMER_NAME, 'fr', 'en')
    WHEN COUNTRY IN ('ES', 'MX') THEN
      SNOWFLAKE.CORTEX.TRANSLATE(CUSTOMER_NAME, 'es', 'en')
    WHEN COUNTRY IN ('IT') THEN
      SNOWFLAKE.CORTEX.TRANSLATE(CUSTOMER_NAME, 'it', 'en')
    WHEN COUNTRY IN ('PT') THEN
      SNOWFLAKE.CORTEX.TRANSLATE(CUSTOMER_NAME, 'pt', 'en')
    ELSE CUSTOMER_NAME
  END AS ENGLISH_NAME,
  CASE
    WHEN COUNTRY IN ('JP', 'KR', 'DE', 'AT', 'CH', 'FR', 'BE', 'ES', 'MX', 'IT', 'PT') THEN TRUE
    ELSE FALSE
  END AS WAS_TRANSLATED
FROM INTEGRATION.DIM_CUSTOMER;

-- ============================================================================
-- 4. ANOMALY DETECTION: Unusual Sales Patterns
-- ============================================================================
-- Detects anomalous sales volumes and amounts that may indicate:
-- - Data quality issues (duplicate orders, wrong currency conversion)
-- - Business events (promotions, supply chain disruptions)
-- - Fraud or unauthorized transactions
--
-- Uses Snowflake ML Anomaly Detection on daily aggregated sales per country.
-- ============================================================================

-- Prepare training data: daily sales aggregated by country
CREATE OR REPLACE VIEW VW_DAILY_SALES_BY_COUNTRY AS
SELECT
  ORDER_DATE AS ts,
  COUNTRY AS series,
  SUM(AMOUNT_EUR) AS total_amount_eur,
  SUM(QTY) AS total_qty,
  COUNT(*) AS order_count
FROM INTEGRATION.FACT_SALES
WHERE ORDER_DATE IS NOT NULL
GROUP BY ORDER_DATE, COUNTRY
ORDER BY ORDER_DATE, COUNTRY;

CREATE OR REPLACE VIEW VW_DAILY_SALES_TRAIN AS
SELECT * FROM INTEGRATION.VW_DAILY_SALES_BY_COUNTRY
WHERE TS < '2025-07-01';

CREATE OR REPLACE VIEW VW_DAILY_SALES_DETECT AS
SELECT * FROM INTEGRATION.VW_DAILY_SALES_BY_COUNTRY
WHERE TS >= '2025-07-01';

-- Build anomaly detection model
-- Note: This uses Snowflake ML's built-in anomaly detection.
-- The model trains on historical patterns and flags outliers.
CREATE OR REPLACE SNOWFLAKE.ML.ANOMALY_DETECTION ALPINE_SALES_ANOMALY_MODEL(
  INPUT_DATA => SYSTEM$REFERENCE('VIEW', 'INTEGRATION.VW_DAILY_SALES_TRAIN'),
  SERIES_COLNAME => 'SERIES',
  TIMESTAMP_COLNAME => 'TS',
  TARGET_COLNAME => 'TOTAL_AMOUNT_EUR',
  LABEL_COLNAME => ''
);

-- Create view to easily query anomaly results
CREATE OR REPLACE TABLE VW_SALES_ANOMALIES AS
SELECT
  TS AS ORDER_DATE,
  SERIES AS COUNTRY,
  Y AS ACTUAL_AMOUNT_EUR,
  FORECAST AS EXPECTED_AMOUNT_EUR,
  IS_ANOMALY,
  PERCENTILE,
  DISTANCE,
  CASE
    WHEN IS_ANOMALY AND Y > FORECAST THEN 'SPIKE - Unusually high sales'
    WHEN IS_ANOMALY AND Y < FORECAST THEN 'DROP - Unusually low sales'
    ELSE 'NORMAL'
  END AS ANOMALY_TYPE,
  CASE
    WHEN IS_ANOMALY AND ABS(DISTANCE) > 3 THEN 'CRITICAL'
    WHEN IS_ANOMALY AND ABS(DISTANCE) > 2 THEN 'WARNING'
    WHEN IS_ANOMALY THEN 'INFO'
    ELSE 'OK'
  END AS SEVERITY
FROM TABLE(ALPINE_SALES_ANOMALY_MODEL!DETECT_ANOMALIES(
  INPUT_DATA => SYSTEM$REFERENCE('VIEW', 'INTEGRATION.VW_DAILY_SALES_DETECT'),
  SERIES_COLNAME => 'SERIES',
  TIMESTAMP_COLNAME => 'TS',
  TARGET_COLNAME => 'TOTAL_AMOUNT_EUR'
))
ORDER BY TS DESC, IS_ANOMALY DESC;

-- Anomaly summary for dashboards
CREATE OR REPLACE VIEW VW_ANOMALY_SUMMARY AS
SELECT
  COUNTRY,
  COUNT(CASE WHEN IS_ANOMALY THEN 1 END) AS TOTAL_ANOMALIES,
  COUNT(CASE WHEN ANOMALY_TYPE = 'SPIKE - Unusually high sales' THEN 1 END) AS SPIKES,
  COUNT(CASE WHEN ANOMALY_TYPE = 'DROP - Unusually low sales' THEN 1 END) AS DROPS,
  COUNT(CASE WHEN SEVERITY = 'CRITICAL' THEN 1 END) AS CRITICAL_COUNT,
  MAX(CASE WHEN IS_ANOMALY THEN ORDER_DATE END) AS LATEST_ANOMALY,
  COUNT(*) AS TOTAL_DAYS_ANALYZED
FROM INTEGRATION.VW_SALES_ANOMALIES
GROUP BY COUNTRY
ORDER BY TOTAL_ANOMALIES DESC;

-- ============================================================================
-- 5. HARMONIZATION HEALTH DASHBOARD VIEW
-- ============================================================================
-- A single view combining all ML-driven insights for executive dashboards.
-- ============================================================================

CREATE OR REPLACE VIEW VW_HARMONIZATION_HEALTH AS
SELECT
  'Total Customers' AS METRIC, COUNT(*)::STRING AS VALUE, 'All 4 ERPs combined' AS DETAIL
  FROM INTEGRATION.DIM_CUSTOMER
UNION ALL
SELECT 'Matched Across Systems', COUNT(*)::STRING, 'Customers in 2+ ERPs'
  FROM INTEGRATION.DIM_CUSTOMER WHERE SOURCE_SYSTEMS LIKE '%+%'
UNION ALL
SELECT 'Unmatched Customers', COUNT(*)::STRING, 'Single-system only'
  FROM INTEGRATION.DIM_CUSTOMER WHERE SOURCE_SYSTEMS NOT LIKE '%+%'
UNION ALL
SELECT 'Missing Segments', COUNT(*)::STRING, 'Candidates for AI_CLASSIFY'
  FROM INTEGRATION.DIM_CUSTOMER WHERE SEGMENT IS NULL OR TRIM(SEGMENT) = ''
UNION ALL
SELECT 'AI Match Suggestions (High)', COUNT(*)::STRING, 'Auto-match candidates'
  FROM INTEGRATION.VW_CORTEX_CROSS_ERP_MATCHES WHERE CONFIDENCE = 'HIGH'
UNION ALL
SELECT 'AI Match Suggestions (Medium)', COUNT(*)::STRING, 'Manual review needed'
  FROM INTEGRATION.VW_CORTEX_CROSS_ERP_MATCHES WHERE CONFIDENCE = 'MEDIUM'
UNION ALL
SELECT 'Source Systems', '4', 'SAP ECC1, SAP ECC2, Oracle EBS, Microsoft D365'
UNION ALL
SELECT 'Countries Covered', (SELECT COUNT(DISTINCT COUNTRY)::STRING FROM INTEGRATION.DIM_CUSTOMER), 'Global coverage'
UNION ALL
SELECT 'Currencies Normalized', '10', 'EUR, GBP, USD, CAD, MXN, JPY, AUD, SGD, INR, KRW';

-- ============================================================================
-- Verification
-- ============================================================================
SELECT * FROM INTEGRATION.VW_HARMONIZATION_HEALTH;
