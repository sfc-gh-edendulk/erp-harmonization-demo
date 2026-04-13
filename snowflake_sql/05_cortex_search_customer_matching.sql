USE WAREHOUSE ALPINE_ICED_WH;
USE DATABASE ALPINE_ICED;
USE SCHEMA INTEGRATION;

-- ============================================================================
-- Cortex Search Service: Customer Matching for ECC1 and ECC2 Harmonization
-- ============================================================================
-- This creates a search service that enables fuzzy matching of customers across
-- the two ERP systems using semantic search with vector embeddings.
--
-- Features:
-- - Fuzzy matching for typos and variations (Café vs Cafe)
-- - Cross-language matching (München vs Munich)
-- - Confidence scores for data steward review
-- ============================================================================

-- ============================================================================
-- Step 1: Create a unified customer search view
-- ============================================================================
-- This view combines customers from both ERP systems with rich search text

CREATE OR REPLACE VIEW INTEGRATION.VW_CUSTOMER_SEARCH AS
WITH ecc1_customers AS (
    SELECT 
        CUSTOMER_ID AS source_customer_id,
        'ECC1' AS source_system,
        NAME AS customer_name,
        CITY,
        COUNTRY,
        CUSTOMER_GROUP AS segment,
        IS_ACTIVE,
        -- Create rich search text combining all relevant fields
        NAME || ' ' || CITY || ' ' || COUNTRY || ' ' || COALESCE(CUSTOMER_GROUP, '') AS search_text,
        -- Create a normalized version for better matching
        UPPER(TRIM(REGEXP_REPLACE(NAME, '[^A-Za-z0-9 ]', ''))) AS normalized_name,
        CREATED_AT AS source_timestamp
    FROM RAW_ECC1.CUSTOMER
    WHERE IS_ACTIVE = TRUE
),
ecc2_customers AS (
    SELECT 
        KUNNR AS source_customer_id,
        'ECC2' AS source_system,
        NAME1 AS customer_name,
        CITY,
        COUNTRY_CODE AS country,
        SEGMENT,
        CASE WHEN STATUS = 'A' THEN TRUE ELSE FALSE END AS is_active,
        -- Create rich search text
        NAME1 || ' ' || CITY || ' ' || COUNTRY_CODE || ' ' || COALESCE(SEGMENT, '') AS search_text,
        -- Normalized version
        UPPER(TRIM(REGEXP_REPLACE(NAME1, '[^A-Za-z0-9 ]', ''))) AS normalized_name,
        CREATED_ON AS source_timestamp
    FROM RAW_ECC2.CUSTOMER
    WHERE STATUS = 'A'
)
SELECT 
    source_customer_id,
    source_system,
    customer_name,
    city,
    country,
    segment,
    is_active,
    search_text,
    normalized_name,
    source_timestamp
FROM ecc1_customers
UNION ALL
SELECT 
    source_customer_id,
    source_system,
    customer_name,
    city,
    country,
    segment,
    is_active,
    search_text,
    normalized_name,
    source_timestamp
FROM ecc2_customers;

-- ============================================================================
-- Step 2: Create Cortex Search Service on the unified customer view
-- ============================================================================
-- This service will index the search_text column for semantic similarity search
-- Note: This service will be queryable by Cortex Analyst and Snowflake Agents

CREATE OR REPLACE CORTEX SEARCH SERVICE INTEGRATION.CSS_CUSTOMER_MATCHING
    ON search_text
    ATTRIBUTES city, country, segment, source_system
    WAREHOUSE = ALPINE_ICED_WH
    TARGET_LAG = '1 minute'
    AS 
    SELECT 
        source_customer_id,
        source_system,
        customer_name,
        city,
        country,
        segment,
        normalized_name,
        search_text
    FROM INTEGRATION.VW_CUSTOMER_SEARCH;

-- ============================================================================
-- Step 3: Create a stored procedure to find similar customers
-- ============================================================================
-- Note: SEARCH_PREVIEW requires constant arguments, so we use a procedure with dynamic SQL

CREATE OR REPLACE PROCEDURE INTEGRATION.FIND_CUSTOMER_MATCHES(
    customer_name_input STRING,
    city_input STRING,
    country_input STRING,
    source_system_input STRING
)
RETURNS TABLE (
    match_customer_id STRING,
    match_source_system STRING,
    match_customer_name STRING,
    match_city STRING,
    match_country STRING,
    match_segment STRING,
    similarity_score FLOAT,
    confidence_level STRING
)
LANGUAGE SQL
AS
$$
DECLARE
    query_json STRING;
    result_table STRING;
BEGIN
    -- Build the JSON query string
    query_json := OBJECT_CONSTRUCT(
        'query', :customer_name_input || ' ' || :city_input || ' ' || :country_input,
        'columns', ARRAY_CONSTRUCT('source_customer_id', 'source_system', 'customer_name', 'city', 'country', 'segment'),
        'filter', OBJECT_CONSTRUCT('@eq', OBJECT_CONSTRUCT('country', :country_input)),
        'limit', 20
    )::STRING;
    
    -- Create result table
    result_table := 'INTEGRATION.TEMP_SEARCH_RESULTS_' || UUID_STRING();
    
    -- Execute search and store results
    EXECUTE IMMEDIATE '
        CREATE OR REPLACE TEMPORARY TABLE ' || result_table || ' AS
        SELECT 
            value:source_customer_id::STRING AS match_customer_id,
            value:source_system::STRING AS match_source_system,
            value:customer_name::STRING AS match_customer_name,
            value:city::STRING AS match_city,
            value:country::STRING AS match_country,
            value:segment::STRING AS match_segment,
            value:score::FLOAT AS similarity_score,
            CASE 
                WHEN value:score::FLOAT >= 0.9 THEN ''HIGH''
                WHEN value:score::FLOAT >= 0.7 THEN ''MEDIUM''
                ELSE ''LOW''
            END AS confidence_level
        FROM TABLE(
            FLATTEN(
                PARSE_JSON(
                    SNOWFLAKE.CORTEX.SEARCH_PREVIEW(
                        ''INTEGRATION.CSS_CUSTOMER_MATCHING'',
                        ''' || query_json || '''
                    )
                )[''results'']
            )
        )
        WHERE value:source_system::STRING != ''' || :source_system_input || '''
        ORDER BY similarity_score DESC
    ';
    
    -- Return results
    LET rs RESULTSET := (EXECUTE IMMEDIATE 'SELECT * FROM ' || result_table);
    RETURN TABLE(rs);
END;
$$;

-- ============================================================================
-- Step 4: Create a table function for batch customer matching
-- ============================================================================
-- This generates match suggestions for all unmatched ECC1 customers

CREATE OR REPLACE PROCEDURE INTEGRATION.GENERATE_CUSTOMER_MATCH_SUGGESTIONS()
RETURNS STRING
LANGUAGE SQL
AS
$$
BEGIN
    -- Create or replace the suggestions table
    CREATE OR REPLACE TABLE INTEGRATION.CUSTOMER_MATCH_SUGGESTIONS AS
    WITH ecc1_customers AS (
        SELECT 
            CUSTOMER_ID,
            NAME AS customer_name,
            CITY,
            COUNTRY
        FROM RAW_ECC1.CUSTOMER
        WHERE IS_ACTIVE = TRUE
        LIMIT 50  -- Process in batches for better performance
    ),
    all_matches AS (
        SELECT 
            e1.CUSTOMER_ID AS ecc1_customer_id,
            e1.customer_name AS ecc1_customer_name,
            e1.CITY AS ecc1_city,
            e1.COUNTRY AS ecc1_country,
            e2.source_customer_id AS ecc2_customer_id,
            e2.customer_name AS ecc2_customer_name,
            e2.city AS ecc2_city,
            e2.country AS ecc2_country,
            -- Calculate simple similarity based on normalized names
            CASE 
                WHEN UPPER(TRIM(REGEXP_REPLACE(e1.customer_name, '[^A-Za-z0-9 ]', ''))) = 
                     UPPER(TRIM(REGEXP_REPLACE(e2.customer_name, '[^A-Za-z0-9 ]', '')))
                THEN 0.95
                WHEN EDITDISTANCE(
                    UPPER(TRIM(REGEXP_REPLACE(e1.customer_name, '[^A-Za-z0-9 ]', ''))),
                    UPPER(TRIM(REGEXP_REPLACE(e2.customer_name, '[^A-Za-z0-9 ]', '')))
                ) <= 3
                THEN 0.85
                WHEN CONTAINS(
                    UPPER(e2.customer_name),
                    UPPER(LEFT(e1.customer_name, GREATEST(5, LENGTH(e1.customer_name) / 2)))
                )
                THEN 0.75
                ELSE 0.50
            END AS similarity_score
        FROM ecc1_customers e1
        CROSS JOIN INTEGRATION.VW_CUSTOMER_SEARCH e2
        WHERE e2.source_system = 'ECC2'
        AND e2.country = e1.COUNTRY
    ),
    scored_matches AS (
        SELECT 
            *,
            CASE 
                WHEN similarity_score >= 0.9 THEN 'HIGH'
                WHEN similarity_score >= 0.7 THEN 'MEDIUM'
                ELSE 'LOW'
            END AS confidence_level,
            -- Check if already harmonized
            CASE 
                WHEN d.CUSTOMER_KEY IS NOT NULL THEN TRUE 
                ELSE FALSE 
            END AS already_harmonized
        FROM all_matches am
        LEFT JOIN INTEGRATION.DIM_CUSTOMER d
            ON d.CUSTOMER_ID_ECC1 = am.ecc1_customer_id
            AND d.CUSTOMER_ID_ECC2 = am.ecc2_customer_id
        WHERE similarity_score >= 0.7  -- Only keep MEDIUM and HIGH
    )
    SELECT 
        ecc1_customer_id,
        ecc1_customer_name,
        ecc1_city,
        ecc1_country,
        ecc2_customer_id,
        ecc2_customer_name,
        ecc2_city,
        ecc2_country,
        ROUND(similarity_score, 3) AS similarity_score,
        confidence_level,
        already_harmonized,
        CASE 
            WHEN already_harmonized THEN 'Already Matched'
            WHEN confidence_level = 'HIGH' THEN 'Auto-Match Candidate'
            ELSE 'Manual Review Required'
        END AS recommendation
    FROM scored_matches
    ORDER BY similarity_score DESC, confidence_level DESC;
    
    RETURN 'Generated ' || (SELECT COUNT(*) FROM INTEGRATION.CUSTOMER_MATCH_SUGGESTIONS) || ' match suggestions';
END;
$$;

-- Create empty table first (required before view can reference it)
CREATE TABLE IF NOT EXISTS INTEGRATION.CUSTOMER_MATCH_SUGGESTIONS (
    ecc1_customer_id STRING,
    ecc1_customer_name STRING,
    ecc1_city STRING,
    ecc1_country STRING,
    ecc2_customer_id STRING,
    ecc2_customer_name STRING,
    ecc2_city STRING,
    ecc2_country STRING,
    similarity_score FLOAT,
    confidence_level STRING,
    already_harmonized BOOLEAN,
    recommendation STRING
);

-- Create a view on top of the suggestions table
CREATE OR REPLACE VIEW INTEGRATION.VW_CUSTOMER_MATCH_SUGGESTIONS AS
SELECT * FROM INTEGRATION.CUSTOMER_MATCH_SUGGESTIONS;

-- Generate initial suggestions
CALL INTEGRATION.GENERATE_CUSTOMER_MATCH_SUGGESTIONS();

-- ============================================================================
-- Verification and Sample Queries
-- ============================================================================

-- Show the search service status
SHOW CORTEX SEARCH SERVICES IN SCHEMA INTEGRATION;

-- View sample customer data in the search view
SELECT * FROM INTEGRATION.VW_CUSTOMER_SEARCH LIMIT 20;

-- ============================================================================
-- Example 1: Find matches for a specific ECC1 customer
-- ============================================================================
/*
CALL INTEGRATION.FIND_CUSTOMER_MATCHES(
    'Patisserie Lumiere',  -- customer name
    'Paris',               -- city
    'FR',                  -- country
    'ECC1'                 -- source system
);
*/

-- ============================================================================
-- Example 2: Regenerate match suggestions and view results
-- ============================================================================
/*
-- Regenerate suggestions (run periodically as data changes)
CALL INTEGRATION.GENERATE_CUSTOMER_MATCH_SUGGESTIONS();

-- View all suggested matches for data steward review
SELECT 
    ecc1_customer_name,
    ecc2_customer_name,
    similarity_score,
    confidence_level,
    recommendation
FROM INTEGRATION.VW_CUSTOMER_MATCH_SUGGESTIONS
WHERE already_harmonized = FALSE
ORDER BY similarity_score DESC
LIMIT 50;
*/

-- ============================================================================
-- Example 3: Direct Cortex Search query with filters
-- ============================================================================
/*
-- Search for "Munich Bakery" and find similar customers
SELECT 
    value:customer_name::STRING AS customer_name,
    value:city::STRING AS city,
    value:country::STRING AS country,
    value:source_system::STRING AS source_system,
    value:score::FLOAT AS score
FROM TABLE(
    FLATTEN(
        PARSE_JSON(
            SNOWFLAKE.CORTEX.SEARCH_PREVIEW(
                'CSS_CUSTOMER_MATCHING',
                '{
                    "query": "Munich Bakery",
                    "columns": ["customer_name", "city", "country", "source_system"],
                    "filter": {"@eq": {"country": "DE"}},
                    "limit": 10
                }'
            )
        )['results']
    )
)
ORDER BY value:score::FLOAT DESC;
*/

-- ============================================================================
-- Example 4: Test fuzzy matching with typos
-- ============================================================================
/*
-- Test 1: "Cafe Lumiere" (no accent) should match "Café Lumière" (with accents)
-- Test 2: "Munchen" should match "München" (different spelling)
-- Test 3: "Brusseles Gourmet" (typo) should match "Brussels Gourmet"

SELECT 
    'Cafe Lumiere' AS search_query,
    value:customer_name::STRING AS matched_name,
    value:source_system::STRING AS source_system,
    value:country::STRING AS country,
    ROUND(value:score::FLOAT, 3) AS similarity_score
FROM TABLE(
    FLATTEN(
        PARSE_JSON(
            SNOWFLAKE.CORTEX.SEARCH_PREVIEW(
                'CSS_CUSTOMER_MATCHING',
                '{
                    "query": "Cafe Lumiere Paris",
                    "columns": ["customer_name", "city", "country", "source_system"],
                    "limit": 5
                }'
            )
        )['results']
    )
)
ORDER BY similarity_score DESC;
*/

-- ============================================================================
-- Example 5: Find specific customer match using Cortex Search directly
-- ============================================================================
/*
-- Direct Cortex Search query for a specific customer
SELECT 
    value:customer_name::STRING AS customer_name,
    value:city::STRING AS city,
    value:country::STRING AS country,
    value:source_system::STRING AS source_system,
    value:segment::STRING AS segment,
    ROUND(value:score::FLOAT, 3) AS similarity_score
FROM TABLE(
    FLATTEN(
        PARSE_JSON(
            SNOWFLAKE.CORTEX.SEARCH_PREVIEW(
                'INTEGRATION.CSS_CUSTOMER_MATCHING',
                '{
                    "query": "Patisserie Lumiere Paris",
                    "columns": ["customer_name", "city", "country", "source_system", "segment"],
                    "filter": {"@eq": {"country": "FR", "source_system": "ECC2"}},
                    "limit": 10
                }'
            )
        )['results']
    )
)
ORDER BY similarity_score DESC;
*/

-- ============================================================================
-- Grant permissions (adjust role as needed)
-- ============================================================================
-- GRANT USAGE ON CORTEX SEARCH SERVICE INTEGRATION.CSS_CUSTOMER_MATCHING TO ROLE DATA_STEWARD_ROLE;
-- GRANT SELECT ON VIEW INTEGRATION.VW_CUSTOMER_MATCH_SUGGESTIONS TO ROLE DATA_STEWARD_ROLE;
-- GRANT USAGE ON FUNCTION INTEGRATION.FIND_CUSTOMER_MATCHES(STRING, STRING, STRING, STRING) TO ROLE DATA_STEWARD_ROLE;

