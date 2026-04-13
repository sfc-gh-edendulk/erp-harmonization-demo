USE WAREHOUSE ALPINE_ICED_WH;
USE DATABASE ALPINE_ICED;

-- ============================================================================
-- Agent-Ready Queries: Production Quality Analytics
-- ============================================================================
-- These queries demonstrate Snowflake Agent/Cortex Analyst capabilities
-- with production quality data integrated with sales data
-- ============================================================================

-- ============================================================================
-- CATEGORY 1: Quality Performance Questions
-- ============================================================================

-- Q1: "What is our overall quality performance?"
SELECT 
    'Overall Quality Metrics' AS metric_category,
    ROUND(AVG(quality_score), 1) AS avg_quality_score,
    ROUND(AVG(oven_efficiency), 1) AS avg_oven_efficiency,
    ROUND(SUM(units_rejected)::FLOAT / NULLIF(SUM(units_produced), 0) * 100, 2) AS rejection_rate_pct,
    COUNT(DISTINCT batch_id) AS total_batches,
    SUM(units_produced) AS total_units_produced
FROM RAW_PRODUCTION.QUALITY_METRICS;

-- Q2: "Which country has the best production quality?"
SELECT 
    country,
    ROUND(AVG(quality_score), 1) AS avg_quality_score,
    COUNT(CASE WHEN quality_grade = 'A' THEN 1 END) AS grade_a_batches,
    COUNT(*) AS total_batches,
    ROUND(COUNT(CASE WHEN quality_grade = 'A' THEN 1 END)::FLOAT / COUNT(*) * 100, 1) AS pct_grade_a
FROM RAW_PRODUCTION.QUALITY_METRICS
GROUP BY country
ORDER BY avg_quality_score DESC;

-- Q3: "How has quality improved over time?"
SELECT 
    YEAR(production_date) AS year,
    ROUND(AVG(quality_score), 1) AS avg_quality_score,
    ROUND(AVG(oven_efficiency), 1) AS avg_oven_efficiency,
    ROUND(SUM(units_rejected)::FLOAT / NULLIF(SUM(units_produced), 0) * 100, 2) AS rejection_rate_pct
FROM RAW_PRODUCTION.QUALITY_METRICS
GROUP BY year
ORDER BY year;

-- Q4: "Which shift produces the highest quality?"
SELECT 
    shift,
    ROUND(AVG(quality_score), 1) AS avg_quality_score,
    COUNT(*) AS batch_count,
    ROUND(AVG(oven_efficiency), 1) AS avg_oven_efficiency
FROM RAW_PRODUCTION.QUALITY_METRICS
GROUP BY shift
ORDER BY avg_quality_score DESC;

-- Q5: "What are the quality issues in our production?"
SELECT 
    'Quality Issues Summary' AS category,
    SUM(CASE WHEN moisture_content > 4.0 OR moisture_content < 2.0 THEN 1 ELSE 0 END) AS moisture_issues,
    SUM(CASE WHEN baking_temp > 200 OR baking_temp < 180 THEN 1 ELSE 0 END) AS temperature_issues,
    SUM(CASE WHEN breakage_rate > 5.0 THEN 1 ELSE 0 END) AS breakage_issues,
    SUM(CASE WHEN oven_efficiency < 85 THEN 1 ELSE 0 END) AS efficiency_issues,
    COUNT(*) AS total_batches
FROM RAW_PRODUCTION.QUALITY_METRICS;

-- ============================================================================
-- CATEGORY 2: Quality-Sales Correlation Questions
-- ============================================================================

-- Q6: "Does higher quality lead to higher sales prices?"
SELECT 
    CASE 
        WHEN avg_quality_score >= 90 THEN 'High Quality (90+)'
        WHEN avg_quality_score >= 80 THEN 'Medium Quality (80-89)'
        ELSE 'Low Quality (<80)'
    END AS quality_tier,
    ROUND(AVG(avg_quality_score), 1) AS avg_quality_score,
    ROUND(AVG(avg_unit_price), 2) AS avg_unit_price,
    SUM(total_revenue) AS total_revenue,
    COUNT(*) AS months
FROM INTEGRATION.VW_QUALITY_SALES_CORRELATION
GROUP BY quality_tier
ORDER BY avg_quality_score DESC;

-- Q7: "Which product groups have the best quality-price correlation?"
SELECT 
    PRODUCT_GROUP,
    ROUND(AVG(avg_quality_score), 1) AS avg_quality_score,
    ROUND(AVG(avg_unit_price), 2) AS avg_unit_price,
    COUNT(CASE WHEN price_quality_correlation = 'HIGH_QUALITY_PREMIUM_PRICE' THEN 1 END) AS premium_price_months,
    COUNT(*) AS total_months
FROM INTEGRATION.VW_QUALITY_SALES_CORRELATION
GROUP BY PRODUCT_GROUP
ORDER BY avg_quality_score DESC;

-- Q8: "Show me months where quality issues impacted sales"
SELECT 
    month,
    COUNTRY,
    PRODUCT_GROUP,
    avg_quality_score,
    avg_rejection_rate,
    total_revenue,
    price_quality_correlation
FROM INTEGRATION.VW_QUALITY_SALES_CORRELATION
WHERE avg_quality_score < 85 
   OR avg_rejection_rate > 4.0
ORDER BY month DESC, COUNTRY;

-- ============================================================================
-- CATEGORY 3: Seasonal and Trend Questions
-- ============================================================================

-- Q9: "Why does quality drop in summer months?"
SELECT 
    month_num,
    CASE 
        WHEN month_num IN (6, 7, 8) THEN 'Summer'
        WHEN month_num IN (12, 1, 2) THEN 'Winter'
        WHEN month_num IN (3, 4, 5) THEN 'Spring'
        ELSE 'Fall'
    END AS season,
    ROUND(AVG(avg_quality_score), 1) AS avg_quality_score,
    ROUND(AVG(avg_moisture_content), 2) AS avg_moisture_content,
    ROUND(AVG(avg_breakage_rate), 2) AS avg_breakage_rate,
    SUM(total_units_produced) AS total_production
FROM INTEGRATION.VW_QUALITY_TRENDS
GROUP BY month_num, season
ORDER BY month_num;

-- Q10: "Show me quality trends by country for 2024-2025"
SELECT 
    month,
    country,
    avg_quality_score,
    rejection_rate_pct,
    total_units_produced
FROM INTEGRATION.VW_QUALITY_TRENDS
WHERE year >= 2024
ORDER BY month DESC, country;

-- ============================================================================
-- CATEGORY 4: Plant Performance Questions
-- ============================================================================

-- Q11: "Which plant is our best performer?"
SELECT 
    plant_code,
    country,
    avg_quality_score,
    overall_rejection_rate,
    total_batches,
    pct_grade_a,
    avg_oven_efficiency
FROM INTEGRATION.VW_PLANT_PERFORMANCE
ORDER BY avg_quality_score DESC
LIMIT 5;

-- Q12: "Which plants need quality improvement?"
SELECT 
    plant_code,
    country,
    avg_quality_score,
    overall_rejection_rate,
    pct_grade_a,
    worst_quality_score AS lowest_score_recorded
FROM INTEGRATION.VW_PLANT_PERFORMANCE
WHERE avg_quality_score < 90 
   OR overall_rejection_rate > 3.0
ORDER BY avg_quality_score ASC;

-- ============================================================================
-- CATEGORY 5: Business Impact Questions
-- ============================================================================

-- Q13: "What is the cost of quality issues?"
WITH rejection_costs AS (
    SELECT 
        country,
        product_group,
        SUM(units_rejected) AS total_rejected_units,
        -- Assume €10 average cost per unit
        SUM(units_rejected) * 10 AS estimated_cost_eur
    FROM RAW_PRODUCTION.QUALITY_METRICS
    WHERE production_date >= DATEADD(year, -1, CURRENT_DATE())
    GROUP BY country, product_group
)
SELECT 
    country,
    product_group,
    total_rejected_units,
    estimated_cost_eur,
    ROUND(estimated_cost_eur / SUM(estimated_cost_eur) OVER () * 100, 1) AS pct_of_total_cost
FROM rejection_costs
ORDER BY estimated_cost_eur DESC;

-- Q14: "How did quality improvements impact revenue growth?"
WITH yearly_metrics AS (
    SELECT 
        year,
        country,
        ROUND(AVG(avg_quality_score), 1) AS avg_quality_score,
        SUM(total_units_produced) AS total_production
    FROM INTEGRATION.VW_QUALITY_TRENDS
    GROUP BY year, country
),
yearly_sales AS (
    SELECT 
        YEAR(ORDER_DATE) AS year,
        COUNTRY,
        SUM(AMOUNT_EUR) AS total_revenue
    FROM INTEGRATION.FACT_SALES
    GROUP BY year, COUNTRY
)
SELECT 
    ys.year,
    ys.COUNTRY,
    ym.avg_quality_score,
    ys.total_revenue,
    LAG(ys.total_revenue) OVER (PARTITION BY ys.COUNTRY ORDER BY ys.year) AS prev_year_revenue,
    ROUND((ys.total_revenue - LAG(ys.total_revenue) OVER (PARTITION BY ys.COUNTRY ORDER BY ys.year)) / 
          NULLIF(LAG(ys.total_revenue) OVER (PARTITION BY ys.COUNTRY ORDER BY ys.year), 0) * 100, 1) AS revenue_growth_pct
FROM yearly_sales ys
LEFT JOIN yearly_metrics ym ON ys.year = ym.year AND ys.COUNTRY = ym.country
WHERE ym.avg_quality_score IS NOT NULL
ORDER BY ys.year DESC, ys.COUNTRY;

-- Q15: "Show me the relationship between promotional spend and quality"
SELECT 
    qs.month,
    qs.COUNTRY,
    qs.PRODUCT_GROUP,
    qs.avg_quality_score,
    qs.total_units_produced,
    ps.promo_spend,
    qs.total_revenue,
    CASE 
        WHEN ps.promo_spend > 50000 AND qs.avg_quality_score >= 90 THEN 'HIGH_SPEND_HIGH_QUALITY'
        WHEN ps.promo_spend > 50000 AND qs.avg_quality_score < 85 THEN 'HIGH_SPEND_QUALITY_RISK'
        WHEN ps.promo_spend <= 50000 AND qs.avg_quality_score >= 90 THEN 'EFFICIENT_OPERATIONS'
        ELSE 'NORMAL'
    END AS operational_status
FROM INTEGRATION.VW_QUALITY_SALES_CORRELATION qs
LEFT JOIN (
    SELECT 
        DATE_TRUNC('MONTH', START_DATE) AS month,
        COUNTRY,
        PRODUCT_GROUP,
        SUM(SPEND_EUR) AS promo_spend
    FROM NON_SAP.PROMOTION_SPEND
    GROUP BY month, COUNTRY, PRODUCT_GROUP
) ps ON qs.month = ps.month AND qs.COUNTRY = ps.COUNTRY AND qs.PRODUCT_GROUP = ps.PRODUCT_GROUP
WHERE qs.month >= '2024-01-01'
ORDER BY qs.month DESC, qs.COUNTRY;

-- ============================================================================
-- CATEGORY 6: Predictive/Forecasting Questions (for Cortex ML)
-- ============================================================================

-- Q16: "What quality score can we expect next month?" (Data preparation for forecasting)
SELECT 
    month AS ds,  -- Date column for forecasting
    country,
    product_group,
    avg_quality_score AS y  -- Target variable for forecasting
FROM INTEGRATION.VW_QUALITY_TRENDS
WHERE year >= 2022
ORDER BY month, country, product_group;

-- Q17: "Which production parameters most impact quality?"
-- (Feature importance analysis - data prep for ML)
SELECT 
    batch_id,
    quality_score AS target,
    moisture_content AS feature_moisture,
    baking_temp AS feature_temp,
    baking_duration AS feature_duration,
    oven_efficiency AS feature_efficiency,
    mixer_speed AS feature_mixer_speed,
    CASE WHEN shift = 'MORNING' THEN 1 ELSE 0 END AS feature_morning_shift,
    CASE WHEN shift = 'NIGHT' THEN 1 ELSE 0 END AS feature_night_shift
FROM RAW_PRODUCTION.QUALITY_METRICS
WHERE production_date >= '2024-01-01';

-- ============================================================================
-- Sample Natural Language Questions for Cortex Analyst/Agent
-- ============================================================================
/*
These questions can be asked in natural language to the Snowflake Agent:

QUALITY PERFORMANCE:
- "What is our overall quality performance?"
- "Which country has the best production quality?"
- "How has quality improved from 2022 to 2025?"
- "Which shift produces the highest quality?"
- "Show me quality issues in our production"

QUALITY-SALES CORRELATION:
- "Does higher quality lead to higher sales prices?"
- "Which product groups have the best quality-price correlation?"
- "Show me months where quality issues impacted sales"

SEASONAL TRENDS:
- "Why does quality drop in summer months?"
- "Show me quality trends by country for 2024-2025"
- "Which season has the best quality scores?"

PLANT PERFORMANCE:
- "Which plant is our best performer?"
- "Which plants need quality improvement?"
- "Compare plant performance across countries"

BUSINESS IMPACT:
- "What is the cost of quality issues?"
- "How did quality improvements impact revenue growth?"
- "Show me the relationship between promotional spend and quality"

OPERATIONAL INSIGHTS:
- "Can we maintain quality during high promotional periods?"
- "What is the rejection rate by product group?"
- "Which production line has the best efficiency?"
- "How does oven efficiency impact quality scores?"

PREDICTIVE:
- "What quality score can we expect next month?"
- "Which factors most impact quality?"
- "Predict quality issues based on current trends"
*/

