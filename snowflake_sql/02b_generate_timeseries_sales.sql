USE WAREHOUSE ALPINE_ICED_WH;
USE DATABASE ALPINE_ICED;
USE SCHEMA RAW_ECC1;

-- ============================================================================
-- Python Stored Procedure: Generate Realistic Time-Series Sales Data
-- ============================================================================
-- This procedure generates sales data with:
-- - Linear growth trend per country
-- - Seasonal patterns (higher in winter/holidays, lower in summer)
-- - Weekly patterns (higher on weekends)
-- - Realistic noise
-- - 2+ years of daily data for forecasting
-- ============================================================================

CREATE OR REPLACE PROCEDURE GENERATE_TIMESERIES_SALES(
    START_DATE DATE,
    END_DATE DATE,
    DAILY_ORDERS_PER_COUNTRY INT
)
RETURNS STRING
LANGUAGE PYTHON
RUNTIME_VERSION = '3.10'
PACKAGES = ('snowflake-snowpark-python', 'pandas', 'numpy')
HANDLER = 'generate_sales'
EXECUTE AS CALLER
AS
$$
import pandas as pd
import numpy as np
from datetime import datetime, timedelta
from snowflake.snowpark import Session

def generate_sales(session: Session, start_date: str, end_date: str, daily_orders_per_country: int) -> str:
    """
    Generate realistic time-series sales data with trends and seasonality.
    
    Features:
    - Linear growth trend (5-10% per year)
    - Seasonal patterns (Q4 highest, Q3 lowest)
    - Weekly patterns (weekends 20% higher)
    - Random noise (±15%)
    """
    
    # Convert dates
    start = pd.to_datetime(start_date)
    end = pd.to_datetime(end_date)
    date_range = pd.date_range(start, end, freq='D')
    
    # Country configurations with positive growth rates for success story
    # Most countries show healthy 8-12% annual growth
    countries_ecc1 = {
        'FR': {'base': 1000, 'growth_rate': 0.12, 'seasonality': 1.3},  # Strong growth in France
        'BE': {'base': 600, 'growth_rate': 0.08, 'seasonality': 1.2},   # Steady growth
        'ES': {'base': 800, 'growth_rate': 0.15, 'seasonality': 1.4},   # Highest growth - promo-driven
        'IT': {'base': 900, 'growth_rate': 0.10, 'seasonality': 1.25}   # Good growth
    }
    
    countries_ecc2 = {
        'DE': {'base': 1200, 'growth_rate': 0.09, 'seasonality': 1.15},  # Solid growth
        'NL': {'base': 700, 'growth_rate': 0.11, 'seasonality': 1.2},    # Strong growth
        'UK': {'base': 1100, 'growth_rate': 0.13, 'seasonality': 1.3},   # Very strong growth
        'AT': {'base': 400, 'growth_rate': 0.07, 'seasonality': 1.1}     # Modest but positive
    }
    
    # Get customers and materials from database
    customers_ecc1 = session.sql("SELECT CUSTOMER_ID, COUNTRY FROM RAW_ECC1.CUSTOMER WHERE IS_ACTIVE = TRUE").to_pandas()
    materials_ecc1 = session.sql("SELECT MATERIAL_ID, PRODUCT_GROUP FROM RAW_ECC1.MATERIAL").to_pandas()
    
    customers_ecc2 = session.sql("SELECT KUNNR AS CUSTOMER_ID, COUNTRY_CODE AS COUNTRY FROM RAW_ECC2.CUSTOMER WHERE STATUS = 'A'").to_pandas()
    materials_ecc2 = session.sql("SELECT MATNR AS MATERIAL_ID, CATEGORY AS PRODUCT_GROUP FROM RAW_ECC2.MATERIAL").to_pandas()
    
    def generate_daily_amount(date, country_config, day_index, total_days):
        """Calculate realistic daily sales amount with trend, seasonality, and noise."""
        
        # 1. Linear trend (growth over time)
        trend = country_config['base'] * (1 + country_config['growth_rate'] * (day_index / total_days))
        
        # 2. Seasonal pattern (month-based)
        month = date.month
        # Q4 (Oct-Dec) is highest, Q3 (Jul-Sep) is lowest
        seasonal_multipliers = {
            1: 1.1, 2: 1.05, 3: 1.0,   # Q1
            4: 0.95, 5: 0.9, 6: 0.85,   # Q2
            7: 0.8, 8: 0.75, 9: 0.85,   # Q3 (summer dip)
            10: 1.2, 11: 1.3, 12: 1.5   # Q4 (holiday peak)
        }
        seasonality = seasonal_multipliers[month] * country_config['seasonality']
        
        # 3. Weekly pattern (weekends higher)
        day_of_week = date.dayofweek
        weekly_multiplier = 1.2 if day_of_week >= 5 else 1.0  # Sat/Sun boost
        
        # 4. Random noise (±15%)
        noise = np.random.uniform(0.85, 1.15)
        
        return trend * seasonality * weekly_multiplier * noise
    
    # Generate ECC1 sales orders
    ecc1_orders = []
    total_days = len(date_range)
    
    for day_index, date in enumerate(date_range):
        for country, config in countries_ecc1.items():
            # Get customers for this country
            country_customers = customers_ecc1[customers_ecc1['COUNTRY'] == country]
            if len(country_customers) == 0:
                continue
                
            # Generate multiple orders per day
            num_orders = daily_orders_per_country
            for _ in range(num_orders):
                customer = country_customers.sample(1).iloc[0]
                material = materials_ecc1.sample(1).iloc[0]
                
                # Calculate realistic order amount
                base_amount = generate_daily_amount(date, config, day_index, total_days)
                order_amount = base_amount / num_orders  # Split daily total across orders
                
                # Quantity proportional to amount (with variation)
                qty = round(order_amount / np.random.uniform(8, 15), 2)
                
                ecc1_orders.append({
                    'SO_ID': f"SO{date.strftime('%Y%m%d')}{country}{np.random.randint(1000, 9999)}",
                    'SO_ITEM': 10,
                    'CUSTOMER_ID': customer['CUSTOMER_ID'],
                    'MATERIAL_ID': material['MATERIAL_ID'],
                    'ORDER_DATE': date.strftime('%Y-%m-%d'),
                    'QTY': qty,
                    'NET_AMOUNT_EUR': round(order_amount, 2),
                    'COUNTRY': country
                })
    
    # Generate ECC2 sales orders
    ecc2_orders = []
    currency_rates = {'EUR': 1.0, 'GBP': 1.15, 'CHF': 0.95}
    
    for day_index, date in enumerate(date_range):
        for country, config in countries_ecc2.items():
            # Get customers for this country
            country_customers = customers_ecc2[customers_ecc2['COUNTRY'] == country]
            if len(country_customers) == 0:
                continue
                
            # Generate multiple orders per day
            num_orders = daily_orders_per_country
            for _ in range(num_orders):
                customer = country_customers.sample(1).iloc[0]
                material = materials_ecc2.sample(1).iloc[0]
                
                # Calculate realistic order amount
                base_amount = generate_daily_amount(date, config, day_index, total_days)
                order_amount = base_amount / num_orders
                
                # Currency for ECC2
                currency = 'GBP' if country == 'UK' else 'EUR'
                local_amount = order_amount / currency_rates[currency]
                
                # Quantity
                qty = round(order_amount / np.random.uniform(8, 15), 2)
                
                ecc2_orders.append({
                    'VBELN': f"V{date.strftime('%Y%m%d')}{country}{np.random.randint(1000, 9999)}",
                    'POSNR': 10,
                    'KUNNR': customer['CUSTOMER_ID'],
                    'MATNR': material['MATERIAL_ID'],
                    'DOC_DATE': date.strftime('%Y-%m-%d'),
                    'QTY': qty,
                    'AMOUNT_LOCAL': round(local_amount, 2),
                    'CURRENCY': currency,
                    'COUNTRY_CODE': country
                })
    
    # Insert into Snowflake
    ecc1_df = pd.DataFrame(ecc1_orders)
    ecc2_df = pd.DataFrame(ecc2_orders)
    
    # Truncate existing data
    session.sql("TRUNCATE TABLE RAW_ECC1.SALES_ORDER").collect()
    session.sql("TRUNCATE TABLE RAW_ECC2.SALES_ORDER").collect()
    
    # Write new data
    session.write_pandas(ecc1_df, "SALES_ORDER", database="ALPINE_ICED", schema="RAW_ECC1", auto_create_table=False)
    session.write_pandas(ecc2_df, "SALES_ORDER", database="ALPINE_ICED", schema="RAW_ECC2", auto_create_table=False)
    
    return f"✅ Generated {len(ecc1_orders)} ECC1 orders and {len(ecc2_orders)} ECC2 orders from {start_date} to {end_date}"

$$;

-- ============================================================================
-- Execute the procedure to generate nearly 4 years of daily sales data
-- ============================================================================
-- Generate from Jan 1, 2022 to Dec 9, 2025 (nearly 4 years for excellent forecasting)
-- With 5 orders per country per day = realistic volume

CALL GENERATE_TIMESERIES_SALES('2022-01-01', '2025-12-09', 5);

-- ============================================================================
-- Refresh all dynamic tables after data load
-- ============================================================================
ALTER DYNAMIC TABLE INTEGRATION.DIM_CUSTOMER REFRESH;
ALTER DYNAMIC TABLE INTEGRATION.DIM_MATERIAL REFRESH;
ALTER DYNAMIC TABLE INTEGRATION.FACT_SALES REFRESH;

ALTER DYNAMIC TABLE CONSUMPTION.DT_SALES_OVERVIEW REFRESH;
ALTER DYNAMIC TABLE CONSUMPTION.DT_SALES_BY_COUNTRY_PRODUCT REFRESH;
ALTER DYNAMIC TABLE CONSUMPTION.DT_SALES_WITH_PROMO REFRESH;

-- ============================================================================
-- Verify the data with aggregation
-- ============================================================================
SELECT 
    DATE_TRUNC('MONTH', ORDER_DATE) AS MONTH,
    COUNTRY,
    COUNT(*) AS ORDERS,
    ROUND(SUM(AMOUNT_EUR), 0) AS TOTAL_AMOUNT_EUR,
    ROUND(AVG(AMOUNT_EUR), 2) AS AVG_ORDER_VALUE
FROM INTEGRATION.FACT_SALES
GROUP BY DATE_TRUNC('MONTH', ORDER_DATE), COUNTRY
ORDER BY MONTH, COUNTRY;

