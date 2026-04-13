USE WAREHOUSE ALPINE_ICED_WH;
USE DATABASE ALPINE_ICED;

-- ============================================================================
-- Production Quality Data Setup: Azure Blob Storage Integration
-- ============================================================================
-- This demonstrates ingesting flat files (CSV) from external storage
-- Simulates IoT sensor data from manufacturing plants
-- ============================================================================

-- ============================================================================
-- Step 1: Create RAW_PRODUCTION schema
-- ============================================================================
CREATE SCHEMA IF NOT EXISTS RAW_PRODUCTION
    COMMENT = 'Raw production and quality metrics from manufacturing plants';

USE SCHEMA RAW_PRODUCTION;

-- ============================================================================
-- Step 2: Create production quality table
-- ============================================================================
CREATE OR REPLACE TABLE RAW_PRODUCTION.QUALITY_METRICS (
    batch_id STRING PRIMARY KEY,
    production_date TIMESTAMP_NTZ,
    plant_code STRING,
    product_group STRING,
    country STRING,
    
    -- Quality metrics from sensors
    moisture_content FLOAT COMMENT 'Moisture percentage (target: 2-4%)',
    baking_temp FLOAT COMMENT 'Baking temperature in Celsius (target: 180-200°C)',
    baking_duration INT COMMENT 'Baking duration in seconds',
    weight_variance FLOAT COMMENT 'Weight variance in grams (target: ±2g)',
    breakage_rate FLOAT COMMENT 'Breakage rate percentage (lower is better)',
    
    -- Production metrics
    units_produced INT COMMENT 'Total units produced in batch',
    units_rejected INT COMMENT 'Units rejected due to quality issues',
    production_line STRING COMMENT 'Production line identifier (LINE_A, LINE_B, LINE_C)',
    shift STRING COMMENT 'Production shift (MORNING, AFTERNOON, NIGHT)',
    
    -- Equipment metrics
    oven_efficiency FLOAT COMMENT 'Oven efficiency percentage',
    mixer_speed INT COMMENT 'Mixer speed in RPM',
    conveyor_speed FLOAT COMMENT 'Conveyor speed in m/min',
    
    -- Calculated quality scores
    quality_score FLOAT COMMENT 'Overall quality score (0-100)',
    quality_grade STRING COMMENT 'Quality grade (A=excellent, B=good, C=acceptable, REJECT)',
    
    -- Metadata
    ingested_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- ============================================================================
-- Step 3: Create file format for CSV ingestion
-- ============================================================================
-- Note: CSV files contain unquoted numeric values and quoted strings
-- Snowflake will auto-convert types based on target table schema
CREATE OR REPLACE FILE FORMAT RAW_PRODUCTION.CSV_FORMAT
    TYPE = 'CSV'
    FIELD_DELIMITER = ','
    RECORD_DELIMITER = '\n'
    SKIP_HEADER = 1
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    TRIM_SPACE = TRUE
    ERROR_ON_COLUMN_COUNT_MISMATCH = FALSE
    ESCAPE = 'NONE'
    ESCAPE_UNENCLOSED_FIELD = '\134'
    DATE_FORMAT = 'AUTO'
    TIMESTAMP_FORMAT = 'YYYY-MM-DD HH24:MI:SS'
    NULL_IF = ('NULL', 'null', '');

-- ============================================================================
-- Step 4: Create internal stage (for demo purposes)
-- ============================================================================
-- Note: In production, you would create an EXTERNAL STAGE pointing to Azure Blob Storage
-- Example:
-- CREATE STAGE azure_production_stage
--   URL = 'azure://mystorageaccount.blob.core.windows.net/production-data'
--   STORAGE_INTEGRATION = azure_integration;

CREATE OR REPLACE STAGE RAW_PRODUCTION.PRODUCTION_FILES
    FILE_FORMAT = RAW_PRODUCTION.CSV_FORMAT
    COMMENT = 'Internal stage for production quality CSV files (simulates Azure Blob)';

-- ============================================================================
-- Step 5: Load CSV files into stage
-- ============================================================================
-- For demo purposes, you'll need to upload the CSV files from the data/ folder
-- In Snowsight: Data > Databases > ALPINE_ICED > RAW_PRODUCTION > Stages > PRODUCTION_FILES
-- Click "+ Files" and upload:
--   - data/production_quality_2022.csv
--   - data/production_quality_2023.csv
--   - data/production_quality_2024.csv
--   - data/production_quality_2025.csv

-- After uploading, verify files are in stage:
LIST @RAW_PRODUCTION.PRODUCTION_FILES;

-- ============================================================================
-- Step 6: Load data from CSV files
-- ============================================================================
-- Truncate existing data before loading (for idempotency)
TRUNCATE TABLE RAW_PRODUCTION.QUALITY_METRICS;

-- Option 1: Explicit column mapping with type casting (recommended)
-- This ensures proper data type conversion from CSV strings to table types
COPY INTO RAW_PRODUCTION.QUALITY_METRICS (
    batch_id,
    production_date,
    plant_code,
    product_group,
    country,
    moisture_content,
    baking_temp,
    baking_duration,
    weight_variance,
    breakage_rate,
    units_produced,
    units_rejected,
    production_line,
    shift,
    oven_efficiency,
    mixer_speed,
    conveyor_speed,
    quality_score,
    quality_grade
)
FROM (
    SELECT 
        $1::STRING,                    -- batch_id
        $2::TIMESTAMP_NTZ,             -- production_date
        $3::STRING,                    -- plant_code
        $4::STRING,                    -- product_group
        $5::STRING,                    -- country
        $6::FLOAT,                     -- moisture_content
        $7::FLOAT,                     -- baking_temp
        $8::INT,                       -- baking_duration
        $9::FLOAT,                     -- weight_variance
        $10::FLOAT,                    -- breakage_rate
        $11::INT,                      -- units_produced
        $12::INT,                      -- units_rejected
        $13::STRING,                   -- production_line
        $14::STRING,                   -- shift
        $15::FLOAT,                    -- oven_efficiency
        $16::INT,                      -- mixer_speed
        $17::FLOAT,                    -- conveyor_speed
        $18::FLOAT,                    -- quality_score
        $19::STRING                    -- quality_grade
    FROM @RAW_PRODUCTION.PRODUCTION_FILES
)
FILE_FORMAT = (FORMAT_NAME = 'RAW_PRODUCTION.CSV_FORMAT')
PATTERN = '.*production_quality.*\.csv'
ON_ERROR = 'CONTINUE'
FORCE = TRUE;

-- Option 2: Simple COPY (if Option 1 has issues, uncomment this)
-- Snowflake will auto-convert types based on table schema
/*
COPY INTO RAW_PRODUCTION.QUALITY_METRICS
FROM @RAW_PRODUCTION.PRODUCTION_FILES
FILE_FORMAT = (FORMAT_NAME = 'RAW_PRODUCTION.CSV_FORMAT')
PATTERN = '.*production_quality.*\.csv'
ON_ERROR = 'CONTINUE'
FORCE = TRUE;
*/

-- Verify loaded data
SELECT COUNT(*) AS total_batches,
       MIN(production_date) AS first_batch,
       MAX(production_date) AS last_batch,
       COUNT(DISTINCT country) AS countries,
       COUNT(DISTINCT product_group) AS product_groups
FROM RAW_PRODUCTION.QUALITY_METRICS;

-- Check data types are correct
SELECT 
    batch_id,
    production_date,
    typeof(moisture_content) AS moisture_type,
    typeof(baking_temp) AS temp_type,
    typeof(units_produced) AS units_type,
    moisture_content,
    baking_temp,
    units_produced
FROM RAW_PRODUCTION.QUALITY_METRICS
LIMIT 5;

-- Quality metrics summary
SELECT 
    country,
    COUNT(*) AS batch_count,
    ROUND(AVG(quality_score), 1) AS avg_quality_score,
    ROUND(AVG(breakage_rate), 2) AS avg_breakage_rate,
    ROUND(AVG(oven_efficiency), 1) AS avg_oven_efficiency
FROM RAW_PRODUCTION.QUALITY_METRICS
GROUP BY country
ORDER BY avg_quality_score DESC;

-- ============================================================================
-- Step 7: Create INTEGRATION views joining quality to sales/materials
-- ============================================================================
USE SCHEMA INTEGRATION;

-- View: Quality metrics enriched with material and sales context
CREATE OR REPLACE VIEW INTEGRATION.VW_PRODUCTION_QUALITY_ENRICHED AS
SELECT 
    q.batch_id,
    q.production_date,
    q.plant_code,
    q.country,
    
    -- Material information
    m.MATERIAL_KEY,
    m.DESCRIPTION AS product_description,
    m.PRODUCT_GROUP,
    m.BASE_UOM,
    
    -- Quality metrics
    q.moisture_content,
    q.baking_temp,
    q.baking_duration,
    q.weight_variance,
    q.breakage_rate,
    
    -- Production metrics
    q.units_produced,
    q.units_rejected,
    ROUND(q.units_rejected::FLOAT / NULLIF(q.units_produced, 0) * 100, 2) AS rejection_rate_pct,
    q.production_line,
    q.shift,
    
    -- Equipment metrics
    q.oven_efficiency,
    q.mixer_speed,
    q.conveyor_speed,
    
    -- Quality assessment
    q.quality_score,
    q.quality_grade,
    
    -- Calculated fields
    CASE 
        WHEN q.quality_score >= 90 THEN 'EXCELLENT'
        WHEN q.quality_score >= 80 THEN 'GOOD'
        WHEN q.quality_score >= 70 THEN 'ACCEPTABLE'
        ELSE 'POOR'
    END AS quality_category,
    
    -- Seasonal context
    QUARTER(q.production_date) AS production_quarter,
    MONTH(q.production_date) AS production_month,
    MONTHNAME(q.production_date) AS production_month_name,
    
    -- Quality issues flags
    CASE WHEN q.moisture_content > 4.0 OR q.moisture_content < 2.0 THEN TRUE ELSE FALSE END AS moisture_issue,
    CASE WHEN q.baking_temp > 200 OR q.baking_temp < 180 THEN TRUE ELSE FALSE END AS temp_issue,
    CASE WHEN q.breakage_rate > 5.0 THEN TRUE ELSE FALSE END AS breakage_issue,
    CASE WHEN q.oven_efficiency < 85 THEN TRUE ELSE FALSE END AS efficiency_issue

FROM RAW_PRODUCTION.QUALITY_METRICS q
LEFT JOIN INTEGRATION.DIM_MATERIAL m
    ON q.product_group = m.PRODUCT_GROUP
    AND q.plant_code LIKE '%' || SUBSTRING(m.PLANT, -2) || '%';  -- Match plant codes

-- View: Quality impact on sales
CREATE OR REPLACE VIEW INTEGRATION.VW_QUALITY_SALES_CORRELATION AS
WITH monthly_quality AS (
    SELECT 
        DATE_TRUNC('MONTH', production_date) AS month,
        country,
        product_group,
        AVG(quality_score) AS avg_quality_score,
        AVG(oven_efficiency) AS avg_oven_efficiency,
        SUM(units_produced) AS total_units_produced,
        SUM(units_rejected) AS total_units_rejected,
        ROUND(SUM(units_rejected)::FLOAT / NULLIF(SUM(units_produced), 0) * 100, 2) AS avg_rejection_rate
    FROM RAW_PRODUCTION.QUALITY_METRICS
    GROUP BY month, country, product_group
),
monthly_sales AS (
    SELECT 
        DATE_TRUNC('MONTH', s.ORDER_DATE) AS month,
        s.COUNTRY,
        m.PRODUCT_GROUP,
        SUM(s.AMOUNT_EUR) AS total_revenue,
        SUM(s.QTY) AS total_quantity_sold,
        ROUND(SUM(s.AMOUNT_EUR) / NULLIF(SUM(s.QTY), 0), 2) AS avg_unit_price,
        COUNT(*) AS order_count
    FROM INTEGRATION.FACT_SALES s
    JOIN INTEGRATION.DIM_MATERIAL m ON s.MATERIAL_KEY = m.MATERIAL_KEY
    GROUP BY month, s.COUNTRY, m.PRODUCT_GROUP
)
SELECT 
    ms.month,
    ms.COUNTRY,
    ms.PRODUCT_GROUP,
    
    -- Sales metrics
    ms.total_revenue,
    ms.total_quantity_sold,
    ms.avg_unit_price,
    ms.order_count,
    
    -- Quality metrics
    mq.avg_quality_score,
    mq.avg_oven_efficiency,
    mq.total_units_produced,
    mq.total_units_rejected,
    mq.avg_rejection_rate,
    
    -- Correlation indicators
    CASE 
        WHEN mq.avg_quality_score >= 90 AND ms.avg_unit_price > (
            SELECT AVG(avg_unit_price) FROM monthly_sales WHERE PRODUCT_GROUP = ms.PRODUCT_GROUP
        ) THEN 'HIGH_QUALITY_PREMIUM_PRICE'
        WHEN mq.avg_quality_score < 80 AND ms.avg_unit_price < (
            SELECT AVG(avg_unit_price) FROM monthly_sales WHERE PRODUCT_GROUP = ms.PRODUCT_GROUP
        ) THEN 'LOW_QUALITY_DISCOUNTED'
        ELSE 'NORMAL'
    END AS price_quality_correlation

FROM monthly_sales ms
LEFT JOIN monthly_quality mq
    ON ms.month = mq.month
    AND ms.COUNTRY = mq.country
    AND ms.PRODUCT_GROUP = mq.product_group
WHERE mq.avg_quality_score IS NOT NULL
ORDER BY ms.month DESC, ms.COUNTRY, ms.PRODUCT_GROUP;

-- View: Quality trends over time
CREATE OR REPLACE VIEW INTEGRATION.VW_QUALITY_TRENDS AS
SELECT 
    DATE_TRUNC('MONTH', production_date) AS month,
    YEAR(production_date) AS year,
    MONTH(production_date) AS month_num,
    country,
    product_group,
    
    -- Quality metrics
    ROUND(AVG(quality_score), 1) AS avg_quality_score,
    ROUND(AVG(oven_efficiency), 1) AS avg_oven_efficiency,
    ROUND(AVG(moisture_content), 2) AS avg_moisture_content,
    ROUND(AVG(breakage_rate), 2) AS avg_breakage_rate,
    
    -- Production metrics
    SUM(units_produced) AS total_units_produced,
    SUM(units_rejected) AS total_units_rejected,
    ROUND(SUM(units_rejected)::FLOAT / NULLIF(SUM(units_produced), 0) * 100, 2) AS rejection_rate_pct,
    
    -- Shift performance
    COUNT(DISTINCT CASE WHEN shift = 'MORNING' THEN batch_id END) AS morning_batches,
    COUNT(DISTINCT CASE WHEN shift = 'AFTERNOON' THEN batch_id END) AS afternoon_batches,
    COUNT(DISTINCT CASE WHEN shift = 'NIGHT' THEN batch_id END) AS night_batches,
    
    -- Quality distribution
    COUNT(CASE WHEN quality_grade = 'A' THEN 1 END) AS grade_a_count,
    COUNT(CASE WHEN quality_grade = 'B' THEN 1 END) AS grade_b_count,
    COUNT(CASE WHEN quality_grade = 'C' THEN 1 END) AS grade_c_count,
    COUNT(CASE WHEN quality_grade = 'REJECT' THEN 1 END) AS reject_count

FROM RAW_PRODUCTION.QUALITY_METRICS
GROUP BY month, year, month_num, country, product_group
ORDER BY month DESC, country, product_group;

-- View: Plant performance comparison
CREATE OR REPLACE VIEW INTEGRATION.VW_PLANT_PERFORMANCE AS
SELECT 
    plant_code,
    country,
    
    -- Overall metrics
    COUNT(DISTINCT batch_id) AS total_batches,
    ROUND(AVG(quality_score), 1) AS avg_quality_score,
    ROUND(AVG(oven_efficiency), 1) AS avg_oven_efficiency,
    
    -- Production efficiency
    SUM(units_produced) AS total_units_produced,
    SUM(units_rejected) AS total_units_rejected,
    ROUND(SUM(units_rejected)::FLOAT / NULLIF(SUM(units_produced), 0) * 100, 2) AS overall_rejection_rate,
    
    -- Quality grade distribution
    ROUND(COUNT(CASE WHEN quality_grade = 'A' THEN 1 END)::FLOAT / COUNT(*) * 100, 1) AS pct_grade_a,
    ROUND(COUNT(CASE WHEN quality_grade = 'B' THEN 1 END)::FLOAT / COUNT(*) * 100, 1) AS pct_grade_b,
    ROUND(COUNT(CASE WHEN quality_grade = 'C' THEN 1 END)::FLOAT / COUNT(*) * 100, 1) AS pct_grade_c,
    
    -- Best and worst performance
    MAX(quality_score) AS best_quality_score,
    MIN(quality_score) AS worst_quality_score,
    
    -- Time range
    MIN(production_date) AS first_batch_date,
    MAX(production_date) AS last_batch_date

FROM RAW_PRODUCTION.QUALITY_METRICS
GROUP BY plant_code, country
ORDER BY avg_quality_score DESC;

-- ============================================================================
-- Verification Queries
-- ============================================================================

-- Check loaded data
SELECT * FROM RAW_PRODUCTION.QUALITY_METRICS ORDER BY production_date DESC LIMIT 10;

-- Check enriched view
SELECT * FROM INTEGRATION.VW_PRODUCTION_QUALITY_ENRICHED LIMIT 10;

-- Check quality-sales correlation
SELECT * FROM INTEGRATION.VW_QUALITY_SALES_CORRELATION 
WHERE month >= '2024-01-01' 
ORDER BY month DESC LIMIT 10;

-- Check quality trends
SELECT * FROM INTEGRATION.VW_QUALITY_TRENDS 
WHERE year = 2024 
ORDER BY month DESC LIMIT 10;

-- Check plant performance
SELECT * FROM INTEGRATION.VW_PLANT_PERFORMANCE;

-- ============================================================================
-- Grant permissions (adjust role as needed)
-- ============================================================================
-- GRANT USAGE ON SCHEMA RAW_PRODUCTION TO ROLE DATA_ANALYST_ROLE;
-- GRANT SELECT ON ALL TABLES IN SCHEMA RAW_PRODUCTION TO ROLE DATA_ANALYST_ROLE;
-- GRANT SELECT ON ALL VIEWS IN SCHEMA INTEGRATION TO ROLE DATA_ANALYST_ROLE;

