# Alpine Iced Bakes Demo Walkthrough

## 1. Prepare the Environment
1. Log into Snowflake with a role that can create warehouses, databases, and shares.
2. Open Worksheet 1 and run `snowflake_sql/01_environment_setup.sql`.
3. Open Worksheet 2 and run `snowflake_sql/02_sample_data.sql`.
4. (Optional) Open Worksheet 3 and run `snowflake_sql/03_data_sharing_setup.sql`.

## 2. Explore the Layers
- **RAW** (`RAW_ECC1`, `RAW_ECC2`): inspect the different ERP column conventions:
  - `RAW_ECC1.CUSTOMER` vs `RAW_ECC2.CUSTOMER` (KUNNR, NAME1, STATUS).
  - `RAW_ECC1.SALES_ORDER` vs `RAW_ECC2.SALES_ORDER` (multi-currency in ECC2).
- **INTEGRATION** (`INTEGRATION` schema): harmonised surrogate keys and crosswalks.
- **CONSUMPTION** (`CONSUMPTION` schema): Power BI views abstracting the source differences.

## 3. Tell the Transformation Story
1. Show a raw comparison:
   ```sql
   SELECT NAME, COUNTRY FROM RAW_ECC1.CUSTOMER WHERE NAME = 'Patisserie Lumiere';
   SELECT NAME1, COUNTRY_CODE FROM RAW_ECC2.CUSTOMER WHERE NAME1 = 'Patisserie Lumiere';
   ```
2. Highlight the harmonised output:
   ```sql
   SELECT * FROM INTEGRATION.DIM_CUSTOMER WHERE CUSTOMER_NAME = 'Patisserie Lumiere';
   ```
3. Emphasise currency standardisation:
   ```sql
   SELECT SOURCE_SYSTEM, CURRENCY, AMOUNT_LOCAL, AMOUNT_EUR
   FROM INTEGRATION.FACT_SALES fs
   JOIN RAW_ECC2.SALES_ORDER so
     ON fs.SOURCE_SYSTEM = 'ECC2'
    AND fs.SOURCE_DOC_ID = so.VBELN
    AND fs.SOURCE_DOC_ITEM = so.POSNR
   WHERE so.CURRENCY = 'GBP';
   ```

## 4. Power BI / BI Tool Connection
1. Use the Snowflake connector with database `ALPINE_ICED`, schema `CONSUMPTION`.
2. Use view `VW_SALES_OVERVIEW` for detailed visuals (dates, segments, product groups).
3. Use view `VW_SALES_BY_COUNTRY_PRODUCT` for executive summaries.
4. Demonstrate slicers by year, country, and source system.

## 5. Data Sharing Narrative
1. Explain the `ALPINE_ICED_SHARE` object that publishes the consumption layer.
2. Show `SHOW SHARES LIKE 'ALPINE_ICED_SHARE';`.
3. Discuss how regional partners could subscribe using `ALTER SHARE ... ADD ACCOUNT`.

## 6. Next Steps & Variations
- Introduce Snowflake Time Travel by querying older versions after making updates.
- Demo zero-copy cloning of `ALPINE_ICED` into a sandbox for experimentation.
- Extend harmonisation logic with slowly changing dimensions or KPIs.

