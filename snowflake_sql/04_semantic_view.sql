USE WAREHOUSE ALPINE_ICED_WH;
USE DATABASE ALPINE_ICED;
USE SCHEMA CONSUMPTION;

-- ============================================================================
-- Semantic View: Alpine Iced Bakes Sales Analytics
-- ============================================================================
-- This semantic view enables natural language queries via Cortex Analyst
-- for sales, customer, and product analysis across harmonized ERP systems.
-- ============================================================================

CREATE OR REPLACE SEMANTIC VIEW SV_SALES_ANALYTICS
TABLES (
    sales AS ALPINE_ICED.INTEGRATION.FACT_SALES PRIMARY KEY (SALES_KEY),
    customer AS ALPINE_ICED.INTEGRATION.DIM_CUSTOMER PRIMARY KEY (CUSTOMER_KEY),
    material AS ALPINE_ICED.INTEGRATION.DIM_MATERIAL PRIMARY KEY (MATERIAL_KEY)
)
RELATIONSHIPS (
    sales_to_customer AS sales.CUSTOMER_KEY REFERENCES customer.CUSTOMER_KEY,
    sales_to_material AS sales.MATERIAL_KEY REFERENCES material.MATERIAL_KEY
)
FACTS (
    sales.quantity_sold AS qty,
    sales.revenue_eur AS amount_eur
)
DIMENSIONS (
    sales.order_date AS order_date,
    sales.country AS country,
    sales.source_system AS source_system,
    sales.source_doc_id AS source_document_id,
    customer.customer_name AS customer_name,
    customer.segment AS customer_segment,
    customer.is_active AS is_active_customer,
    customer.source_systems AS customer_source_systems,
    customer.country AS customer_country,
    material.description AS product_description,
    material.product_group AS product_group,
    material.base_uom AS unit_of_measure
)
METRICS (
    sales.total_revenue AS SUM(amount_eur),
    sales.avg_order_value AS AVG(amount_eur),
    sales.total_quantity AS SUM(qty),
    sales.avg_quantity AS AVG(qty),
    sales.order_count AS COUNT(*),
    sales.unique_customers AS COUNT(DISTINCT customer_key),
    sales.unique_products AS COUNT(DISTINCT material_key)
)
COMMENT = 'Semantic view for Alpine Iced Bakes sales analytics across harmonized ERP systems (ECC1 + ECC2). Supports natural language queries via Cortex Analyst for revenue, customer, and product analysis. Data spans 2022-2024 with 42,880+ order lines across 8 countries.';

-- ============================================================================
-- Grant access to semantic view
-- ============================================================================
-- Grant SELECT on the semantic view to roles that will use Cortex Analyst
-- Adjust role name as needed for your environment

-- Example: GRANT SELECT ON SEMANTIC VIEW CONSUMPTION.SV_SALES_ANALYTICS TO ROLE CORTEX_ANALYST_ROLE;

-- ============================================================================
-- Verify the semantic view
-- ============================================================================
SHOW SEMANTIC VIEWS IN SCHEMA CONSUMPTION;

-- Test querying the semantic view directly
SELECT * FROM CONSUMPTION.SV_SALES_ANALYTICS LIMIT 10;

-- ============================================================================
-- Agent Integration: Enable Cortex Analyst to use this semantic view
-- ============================================================================
-- Once created, this semantic view can be used with:
-- 1. Cortex Analyst (natural language SQL generation)
-- 2. Snowflake Agents (agentic workflows and actions)
-- 3. Cortex Search (via the customer matching service)

-- To use with Cortex Analyst:
-- 1. Go to Snowsight > AI & ML > Cortex Analyst
-- 2. Select ALPINE_ICED.CONSUMPTION.SV_SALES_ANALYTICS
-- 3. Ask questions in natural language

-- To use with Snowflake Agents:
-- CREATE AGENT IF NOT EXISTS agents.alpine_sales_agent
-- WAREHOUSE = ALPINE_ICED_WH
-- SEMANTIC_VIEW = ALPINE_ICED.CONSUMPTION.SV_SALES_ANALYTICS
-- CORTEX_SEARCH_SERVICES = (ALPINE_ICED.INTEGRATION.CSS_CUSTOMER_MATCHING)
-- COMMENT = 'Agent for Alpine Iced sales analytics and customer matching';

-- ============================================================================
-- Example Natural Language Questions for Cortex Analyst
-- ============================================================================
/*
Once this semantic view is connected to Cortex Analyst, users can ask:

REVENUE QUESTIONS:
- "What was the total revenue in 2024?"
- "Show me revenue by country for the last 6 months"
- "Which product group generated the most revenue?"
- "What is the average order value by customer segment?"
- "Compare Q4 2023 revenue to Q4 2024"

CUSTOMER QUESTIONS:
- "How many unique customers do we have?"
- "Which customers appear in both ERP systems?"
- "Show me the top 10 customers by revenue"
- "What percentage of revenue comes from HORECA segment?"
- "Which country has the most unique customers?"

PRODUCT QUESTIONS:
- "What are the top 5 selling products by quantity?"
- "Show me revenue by product group for France"
- "Which products have the highest average price?"
- "How many different products did we sell last month?"

TREND QUESTIONS:
- "Show me monthly revenue trend for 2024"
- "Is revenue growing or declining by country?"
- "What day of the week has the highest sales?"
- "Which quarter typically has the highest revenue?"

CROSS-DIMENSIONAL QUESTIONS:
- "What is the revenue breakdown by customer segment and product group?"
- "Compare revenue between ECC1 and ECC2 systems"
- "Show me the average order value by country and month"
- "Which customer segment buys the most of each product group?"

HARMONIZATION QUESTIONS:
- "How many customers are in both ERP systems?"
- "Show me revenue from cross-system customers vs single-system customers"
- "Which countries have customers in both ERP systems?"
- "What is the revenue contribution from ECC1+ECC2 customers?"
*/
