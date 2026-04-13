USE WAREHOUSE ALPINE_ICED_WH;
USE DATABASE ALPINE_ICED;

-- ============================================================================
-- Snowflake Agent Setup: Alpine Iced Sales & Customer Matching Agent
-- ============================================================================
-- This creates a Snowflake Agent that can:
-- 1. Answer natural language questions about sales data (via semantic view)
-- 2. Find customer matches across ERP systems (via Cortex Search)
-- 3. Take actions like suggesting harmonizations
-- ============================================================================

-- ============================================================================
-- Prerequisites Check
-- ============================================================================
-- Verify semantic view exists
SHOW SEMANTIC VIEWS LIKE 'SV_SALES_ANALYTICS' IN SCHEMA CONSUMPTION;

-- Verify Cortex Search service exists
SHOW CORTEX SEARCH SERVICES LIKE 'CSS_CUSTOMER_MATCHING' IN SCHEMA INTEGRATION;

-- ============================================================================
-- Step 1: Create schema for agents
-- ============================================================================
CREATE SCHEMA IF NOT EXISTS ALPINE_ICED.AGENTS
    COMMENT = 'Schema for Snowflake Agents and related objects';

USE SCHEMA AGENTS;

-- ============================================================================
-- Step 2: Create helper functions for the agent
-- ============================================================================

-- Function: Get customer match confidence
CREATE OR REPLACE FUNCTION AGENTS.GET_MATCH_CONFIDENCE(
    ecc1_customer STRING,
    ecc2_customer STRING
)
RETURNS STRING
LANGUAGE SQL
AS
$$
    SELECT 
        CASE 
            WHEN similarity_score >= 0.9 THEN 'HIGH - Auto-match recommended'
            WHEN similarity_score >= 0.7 THEN 'MEDIUM - Manual review needed'
            ELSE 'LOW - Likely not a match'
        END
    FROM INTEGRATION.VW_CUSTOMER_MATCH_SUGGESTIONS
    WHERE ecc1_customer_name = ecc1_customer
    AND ecc2_customer_name = ecc2_customer
    LIMIT 1
$$;

-- Function: Get harmonization statistics
CREATE OR REPLACE FUNCTION AGENTS.GET_HARMONIZATION_STATS()
RETURNS TABLE (
    metric STRING,
    value NUMBER,
    description STRING
)
LANGUAGE SQL
AS
$$
    SELECT 'Total Customers in ECC1' AS metric, 
           COUNT(*) AS value,
           'Active customers in Southern Europe ERP' AS description
    FROM RAW_ECC1.CUSTOMER WHERE IS_ACTIVE = TRUE
    UNION ALL
    SELECT 'Total Customers in ECC2' AS metric, 
           COUNT(*) AS value,
           'Active customers in Northern Europe ERP' AS description
    FROM RAW_ECC2.CUSTOMER WHERE STATUS = 'A'
    UNION ALL
    SELECT 'Harmonized Customers' AS metric, 
           COUNT(*) AS value,
           'Deduplicated customers in DIM_CUSTOMER' AS description
    FROM INTEGRATION.DIM_CUSTOMER
    UNION ALL
    SELECT 'Cross-System Customers' AS metric, 
           COUNT(*) AS value,
           'Customers present in both ERP systems' AS description
    FROM INTEGRATION.DIM_CUSTOMER WHERE SOURCE_SYSTEMS = 'ECC1+ECC2'
    UNION ALL
    SELECT 'Unmatched High-Confidence' AS metric, 
           COUNT(*) AS value,
           'Potential duplicates requiring review' AS description
    FROM INTEGRATION.VW_CUSTOMER_MATCH_SUGGESTIONS 
    WHERE confidence_level = 'HIGH' AND already_harmonized = FALSE
$$;

-- ============================================================================
-- Step 3: Create the Snowflake Agent
-- ============================================================================
-- Note: Snowflake Agents are in preview. Adjust syntax as needed for your account.

/*
CREATE OR REPLACE AGENT AGENTS.ALPINE_SALES_AGENT
    WAREHOUSE = ALPINE_ICED_WH
    SEMANTIC_VIEW = ALPINE_ICED.CONSUMPTION.SV_SALES_ANALYTICS
    CORTEX_SEARCH_SERVICES = (ALPINE_ICED.INTEGRATION.CSS_CUSTOMER_MATCHING)
    DESCRIPTION = 'AI agent for Alpine Iced Bakes sales analytics and customer harmonization'
    INSTRUCTIONS = '
You are an AI assistant for Alpine Iced Bakes, a European biscuit manufacturer.

Your capabilities:
1. Answer questions about sales, customers, products, and revenue
2. Find potential customer duplicates across two ERP systems (ECC1 and ECC2)
3. Provide harmonization statistics and recommendations

Context:
- Alpine Iced operates two regional ERPs:
  - ECC1: Southern Europe (France, Belgium, Spain, Italy)
  - ECC2: Northern Europe (Germany, Netherlands, UK, Austria)
- Data has been harmonized in the INTEGRATION layer
- You have access to 3 years of sales data (2022-2024)

When asked about:
- SALES: Use the semantic view (SV_SALES_ANALYTICS) to query revenue, orders, quantities
- CUSTOMERS: Use Cortex Search (CSS_CUSTOMER_MATCHING) to find similar names across systems
- HARMONIZATION: Use the helper functions to get statistics

Example questions you can answer:
- "What was our total revenue in 2024?"
- "Which customers might be duplicated between ECC1 and ECC2?"
- "Show me top products by revenue in France"
- "Find customers with similar names to Cafe Lumiere"
- "What percentage of customers are in both systems?"

Always provide:
- Clear, concise answers
- Confidence levels when suggesting customer matches
- Data-driven recommendations
'
    COMMENT = 'Alpine Iced Bakes AI Agent - Sales Analytics & Customer Harmonization';
*/

-- Alternative: Create agent configuration as a view for documentation
CREATE OR REPLACE VIEW AGENTS.VW_AGENT_CONFIGURATION AS
SELECT 
    'ALPINE_SALES_AGENT' AS agent_name,
    'ALPINE_ICED_WH' AS warehouse,
    'ALPINE_ICED.CONSUMPTION.SV_SALES_ANALYTICS' AS semantic_view,
    'ALPINE_ICED.INTEGRATION.CSS_CUSTOMER_MATCHING' AS cortex_search_service,
    'AI agent for sales analytics and customer harmonization' AS description,
    ARRAY_CONSTRUCT(
        'Answer sales and revenue questions',
        'Find customer duplicates across ERPs',
        'Provide harmonization statistics',
        'Suggest data quality improvements'
    ) AS capabilities;

-- ============================================================================
-- Step 4: Create example queries for the agent
-- ============================================================================

CREATE OR REPLACE VIEW AGENTS.VW_AGENT_EXAMPLE_QUERIES AS
SELECT 
    'Sales Analysis' AS category,
    'What was our total revenue in Q4 2024?' AS example_question,
    'Uses semantic view to aggregate sales data by quarter' AS how_it_works
UNION ALL
SELECT 
    'Sales Analysis',
    'Show me the top 10 customers by revenue',
    'Queries semantic view with ORDER BY and LIMIT'
UNION ALL
SELECT 
    'Customer Matching',
    'Find customers similar to "Cafe Lumiere"',
    'Uses Cortex Search to find semantic matches across ECC1 and ECC2'
UNION ALL
SELECT 
    'Customer Matching',
    'Are there any customers in both ERP systems that we missed?',
    'Queries VW_CUSTOMER_MATCH_SUGGESTIONS for unmatched high-confidence pairs'
UNION ALL
SELECT 
    'Harmonization Stats',
    'How many customers are harmonized?',
    'Calls GET_HARMONIZATION_STATS() function'
UNION ALL
SELECT 
    'Data Quality',
    'Show me potential duplicate customers',
    'Queries VW_CUSTOMER_MATCH_SUGGESTIONS with HIGH confidence filter'
UNION ALL
SELECT 
    'Product Analysis',
    'Which product group sells best in Germany?',
    'Filters semantic view by country = DE and groups by product_group'
UNION ALL
SELECT 
    'Trend Analysis',
    'Is revenue growing or declining by country?',
    'Uses semantic view with window functions for trend calculation';

-- ============================================================================
-- Step 5: Create a simplified query interface for the agent
-- ============================================================================

-- View: Quick access to customer matching for agents
CREATE OR REPLACE VIEW AGENTS.VW_QUICK_CUSTOMER_SEARCH AS
SELECT 
    source_customer_id,
    source_system,
    customer_name,
    city,
    country,
    segment,
    search_text
FROM INTEGRATION.VW_CUSTOMER_SEARCH
WHERE is_active = TRUE;

-- View: Quick access to match suggestions for agents
CREATE OR REPLACE VIEW AGENTS.VW_QUICK_MATCH_SUGGESTIONS AS
SELECT 
    ecc1_customer_name,
    ecc2_customer_name,
    ROUND(similarity_score, 3) AS score,
    confidence_level AS confidence,
    recommendation,
    ecc1_country AS country
FROM INTEGRATION.VW_CUSTOMER_MATCH_SUGGESTIONS
WHERE already_harmonized = FALSE
ORDER BY similarity_score DESC;

-- ============================================================================
-- Step 6: Grant permissions for agent usage
-- ============================================================================
-- Adjust role name as needed

-- GRANT USAGE ON SCHEMA AGENTS TO ROLE CORTEX_AGENT_ROLE;
-- GRANT SELECT ON ALL VIEWS IN SCHEMA AGENTS TO ROLE CORTEX_AGENT_ROLE;
-- GRANT USAGE ON ALL FUNCTIONS IN SCHEMA AGENTS TO ROLE CORTEX_AGENT_ROLE;
-- GRANT SELECT ON SEMANTIC VIEW CONSUMPTION.SV_SALES_ANALYTICS TO ROLE CORTEX_AGENT_ROLE;
-- GRANT USAGE ON CORTEX SEARCH SERVICE INTEGRATION.CSS_CUSTOMER_MATCHING TO ROLE CORTEX_AGENT_ROLE;

-- ============================================================================
-- Verification and Testing
-- ============================================================================

-- Test 1: Check harmonization statistics
SELECT * FROM TABLE(AGENTS.GET_HARMONIZATION_STATS());

-- Test 2: View agent configuration
SELECT * FROM AGENTS.VW_AGENT_CONFIGURATION;

-- Test 3: View example queries
SELECT * FROM AGENTS.VW_AGENT_EXAMPLE_QUERIES;

-- Test 4: Quick customer search
SELECT * FROM AGENTS.VW_QUICK_CUSTOMER_SEARCH LIMIT 10;

-- Test 5: Quick match suggestions
SELECT * FROM AGENTS.VW_QUICK_MATCH_SUGGESTIONS LIMIT 10;

-- Test 6: Test customer match confidence function
SELECT AGENTS.GET_MATCH_CONFIDENCE(
    'Patisserie Lumiere',
    'Patisserie Lumière'
) AS confidence_assessment;

-- ============================================================================
-- Usage Instructions
-- ============================================================================
/*
Once the agent is created, you can interact with it via:

1. Snowsight UI:
   - Navigate to AI & ML > Agents
   - Select ALPINE_SALES_AGENT
   - Type natural language questions

2. Python API:
   ```python
   from snowflake.snowpark import Session
   from snowflake.cortex import Agent
   
   session = Session.builder.configs(connection_params).create()
   agent = Agent("ALPINE_ICED.AGENTS.ALPINE_SALES_AGENT", session)
   
   # Ask questions
   response = agent.chat("What was our revenue in Q4 2024?")
   print(response)
   
   # Search for customer matches
   response = agent.chat("Find customers similar to Cafe Lumiere")
   print(response)
   ```

3. SQL:
   ```sql
   -- Query semantic view directly
   SELECT * FROM CONSUMPTION.SV_SALES_ANALYTICS;
   
   -- Search for customers
   SELECT * FROM TABLE(
       SNOWFLAKE.CORTEX.SEARCH_PREVIEW(
           'INTEGRATION.CSS_CUSTOMER_MATCHING',
           '{"query": "Cafe Lumiere", "limit": 5}'
       )
   );
   ```

Example Questions for the Agent:
- "What was our total revenue in 2024?"
- "Show me the top 10 customers by revenue"
- "Which product group sells best in Germany?"
- "Find customers similar to Munich Bakery"
- "Are there any duplicate customers between ECC1 and ECC2?"
- "What percentage of our customers are in both ERP systems?"
- "Show me revenue trend by country for the last 6 months"
- "Which customers in France might be duplicates?"
*/

