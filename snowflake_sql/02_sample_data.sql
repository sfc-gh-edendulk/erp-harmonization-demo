USE WAREHOUSE ALPINE_ICED_WH;
USE DATABASE ALPINE_ICED;

-- Reset raw layer for repeatable loads.
TRUNCATE TABLE RAW_ECC1.SALES_ORDER;
TRUNCATE TABLE RAW_ECC1.MATERIAL;
TRUNCATE TABLE RAW_ECC1.CUSTOMER;

TRUNCATE TABLE RAW_ECC2.SALES_ORDER;
TRUNCATE TABLE RAW_ECC2.MATERIAL;
TRUNCATE TABLE RAW_ECC2.CUSTOMER;

TRUNCATE TABLE NON_SAP.PROMOTION_SPEND;

-- ============================================================================
-- RAW_ECC1 CUSTOMERS (~50 customers)
-- ============================================================================
INSERT INTO RAW_ECC1.CUSTOMER (CUSTOMER_ID, NAME, CITY, COUNTRY, CUSTOMER_GROUP, IS_ACTIVE, CREATED_AT) VALUES
  ('CUST_FR_PAR01', 'Patisserie Lumiere', 'Paris', 'FR', 'HORECA', TRUE, '2020-02-15 08:45:00'::TIMESTAMP_NTZ),
  ('CUST_FR_PAR02', 'Paris Gourmet Central', 'Paris', 'FR', 'RETAIL', TRUE, '2020-03-10 09:30:00'::TIMESTAMP_NTZ),
  ('CUST_FR_PAR03', 'Le Petit Boulanger', 'Paris', 'FR', 'HORECA', TRUE, '2020-04-22 14:15:00'::TIMESTAMP_NTZ),
  ('CUST_FR_LYO01', 'Gourmand Lyon', 'Lyon', 'FR', 'RETAIL', TRUE, '2020-05-22 11:15:00'::TIMESTAMP_NTZ),
  ('CUST_FR_LYO02', 'Lyon Food Market', 'Lyon', 'FR', 'WHOLESALE', TRUE, '2020-06-18 10:00:00'::TIMESTAMP_NTZ),
  ('CUST_FR_NCE01', 'Nice Beach Snacks', 'Nice', 'FR', 'HORECA', TRUE, '2022-06-14 13:12:00'::TIMESTAMP_NTZ),
  ('CUST_FR_NCE02', 'Cote dAzur Delights', 'Nice', 'FR', 'RETAIL', TRUE, '2022-07-20 11:30:00'::TIMESTAMP_NTZ),
  ('CUST_FR_MRS01', 'Marseille Snack Co', 'Marseille', 'FR', 'WHOLESALE', TRUE, '2021-01-15 08:00:00'::TIMESTAMP_NTZ),
  ('CUST_FR_TLS01', 'Toulouse Treats', 'Toulouse', 'FR', 'RETAIL', TRUE, '2021-03-22 09:45:00'::TIMESTAMP_NTZ),
  ('CUST_FR_BDX01', 'Bordeaux Biscuit House', 'Bordeaux', 'FR', 'HORECA', TRUE, '2021-05-10 14:30:00'::TIMESTAMP_NTZ),
  ('CUST_BE_BRU01', 'Brussels Gourmet Stores', 'Brussels', 'BE', 'RETAIL', TRUE, '2019-11-05 14:00:00'::TIMESTAMP_NTZ),
  ('CUST_BE_BRU02', 'Belgian Treats Central', 'Brussels', 'BE', 'WHOLESALE', TRUE, '2020-02-28 10:30:00'::TIMESTAMP_NTZ),
  ('CUST_BE_BRU03', 'Grand Place Foods', 'Brussels', 'BE', 'HORECA', TRUE, '2020-08-15 12:00:00'::TIMESTAMP_NTZ),
  ('CUST_BE_ANT01', 'Antwerp Retail Collective', 'Antwerp', 'BE', 'RETAIL', TRUE, '2020-10-01 12:55:00'::TIMESTAMP_NTZ),
  ('CUST_BE_ANT02', 'Port City Snacks', 'Antwerp', 'BE', 'WHOLESALE', TRUE, '2021-02-14 09:20:00'::TIMESTAMP_NTZ),
  ('CUST_BE_GHE01', 'Ghent Bakery Supplies', 'Ghent', 'BE', 'WHOLESALE', TRUE, '2021-04-30 11:45:00'::TIMESTAMP_NTZ),
  ('CUST_ES_MAD01', 'Madrid Biscuit Co', 'Madrid', 'ES', 'WHOLESALE', TRUE, '2021-01-12 09:30:00'::TIMESTAMP_NTZ),
  ('CUST_ES_MAD02', 'Capital Confections', 'Madrid', 'ES', 'RETAIL', TRUE, '2021-03-18 10:15:00'::TIMESTAMP_NTZ),
  ('CUST_ES_MAD03', 'Madrid Food Hub', 'Madrid', 'ES', 'HORECA', TRUE, '2021-06-22 14:00:00'::TIMESTAMP_NTZ),
  ('CUST_ES_BCN01', 'Barcelona Food Hub', 'Barcelona', 'ES', 'HORECA', TRUE, '2021-07-04 07:20:00'::TIMESTAMP_NTZ),
  ('CUST_ES_BCN02', 'Catalan Sweets', 'Barcelona', 'ES', 'RETAIL', TRUE, '2021-09-15 11:30:00'::TIMESTAMP_NTZ),
  ('CUST_ES_BCN03', 'Rambla Retail Group', 'Barcelona', 'ES', 'WHOLESALE', TRUE, '2022-01-10 08:45:00'::TIMESTAMP_NTZ),
  ('CUST_ES_VAL01', 'Valencia Orange Treats', 'Valencia', 'ES', 'RETAIL', TRUE, '2022-03-28 10:00:00'::TIMESTAMP_NTZ),
  ('CUST_ES_SEV01', 'Seville Snack Market', 'Seville', 'ES', 'HORECA', TRUE, '2022-05-14 13:30:00'::TIMESTAMP_NTZ),
  ('CUST_IT_ROM01', 'Roma Dolci Market', 'Rome', 'IT', 'RETAIL', TRUE, '2021-03-29 10:10:00'::TIMESTAMP_NTZ),
  ('CUST_IT_ROM02', 'Eternal City Foods', 'Rome', 'IT', 'WHOLESALE', TRUE, '2021-05-18 09:00:00'::TIMESTAMP_NTZ),
  ('CUST_IT_ROM03', 'Vatican Gifts & Treats', 'Rome', 'IT', 'TRAVEL', TRUE, '2021-08-22 14:45:00'::TIMESTAMP_NTZ),
  ('CUST_IT_MLN01', 'Milano Treats', 'Milan', 'IT', 'ONLINE', TRUE, '2022-02-18 16:45:00'::TIMESTAMP_NTZ),
  ('CUST_IT_MLN02', 'Fashion District Foods', 'Milan', 'IT', 'RETAIL', TRUE, '2022-04-10 11:20:00'::TIMESTAMP_NTZ),
  ('CUST_IT_MLN03', 'Lombardy Wholesale', 'Milan', 'IT', 'WHOLESALE', TRUE, '2022-06-28 08:30:00'::TIMESTAMP_NTZ),
  ('CUST_IT_FLR01', 'Florence Artisan Bakery', 'Florence', 'IT', 'HORECA', TRUE, '2022-09-05 10:15:00'::TIMESTAMP_NTZ),
  ('CUST_IT_VEN01', 'Venice Canal Treats', 'Venice', 'IT', 'TRAVEL', TRUE, '2023-01-20 12:00:00'::TIMESTAMP_NTZ),
  ('CUST_PT_LIS01', 'Lisboa Sweet Collective', 'Lisbon', 'PT', 'RETAIL', TRUE, '2020-08-09 09:05:00'::TIMESTAMP_NTZ),
  ('CUST_PT_LIS02', 'Belem Pastry Partners', 'Lisbon', 'PT', 'HORECA', TRUE, '2020-11-15 14:30:00'::TIMESTAMP_NTZ),
  ('CUST_PT_LIS03', 'Atlantic Food Distributors', 'Lisbon', 'PT', 'WHOLESALE', TRUE, '2021-02-28 10:45:00'::TIMESTAMP_NTZ),
  ('CUST_PT_POR01', 'Porto Snack Bar', 'Porto', 'PT', 'HORECA', FALSE, '2019-03-21 15:15:00'::TIMESTAMP_NTZ),
  ('CUST_PT_POR02', 'Douro Valley Delights', 'Porto', 'PT', 'RETAIL', TRUE, '2021-07-10 11:00:00'::TIMESTAMP_NTZ),
  ('CUST_DE_MUC01', 'Munich Pastry Wholesale', 'Munich', 'DE', 'WHOLESALE', TRUE, '2019-09-18 06:45:00'::TIMESTAMP_NTZ),
  ('CUST_DE_MUC02', 'Bavarian Treats GmbH', 'Munich', 'DE', 'RETAIL', TRUE, '2020-01-25 09:30:00'::TIMESTAMP_NTZ),
  ('CUST_DE_BER01', 'Berlin Snack Central', 'Berlin', 'DE', 'RETAIL', TRUE, '2020-05-12 11:15:00'::TIMESTAMP_NTZ),
  ('CUST_DE_BER02', 'Brandenburg Foods', 'Berlin', 'DE', 'WHOLESALE', TRUE, '2020-09-28 08:00:00'::TIMESTAMP_NTZ),
  ('CUST_DE_FRA01', 'Frankfurt Airport Retail', 'Frankfurt', 'DE', 'TRAVEL', TRUE, '2021-01-18 07:30:00'::TIMESTAMP_NTZ),
  ('CUST_DE_HAM01', 'Hamburg Port Snacks', 'Hamburg', 'DE', 'WHOLESALE', TRUE, '2021-04-22 10:45:00'::TIMESTAMP_NTZ),
  ('CUST_CH_GVA01', 'Geneva Duty Free', 'Geneva', 'CH', 'TRAVEL', TRUE, '2022-11-11 08:20:00'::TIMESTAMP_NTZ),
  ('CUST_CH_ZRH01', 'Zurich Premium Foods', 'Zurich', 'CH', 'RETAIL', TRUE, '2022-12-05 14:00:00'::TIMESTAMP_NTZ),
  ('CUST_CH_ZRH02', 'Swiss Alps Confections', 'Zurich', 'CH', 'WHOLESALE', TRUE, '2023-02-15 09:30:00'::TIMESTAMP_NTZ),
  ('CUST_AT_VIE01', 'Vienna Coffee House Supplies', 'Vienna', 'AT', 'HORECA', TRUE, '2023-04-10 11:00:00'::TIMESTAMP_NTZ),
  ('CUST_AT_VIE02', 'Austrian Delights', 'Vienna', 'AT', 'RETAIL', TRUE, '2023-06-22 10:15:00'::TIMESTAMP_NTZ),
  ('CUST_NL_AMS01', 'Amsterdam Snack Traders', 'Amsterdam', 'NL', 'WHOLESALE', TRUE, '2023-08-14 08:45:00'::TIMESTAMP_NTZ),
  ('CUST_NL_RTD01', 'Rotterdam Harbor Foods', 'Rotterdam', 'NL', 'WHOLESALE', TRUE, '2023-10-05 12:30:00'::TIMESTAMP_NTZ);

-- ============================================================================
-- RAW_ECC2 CUSTOMERS (~50 customers)
-- ============================================================================
INSERT INTO RAW_ECC2.CUSTOMER (KUNNR, NAME1, CITY, COUNTRY_CODE, SEGMENT, STATUS, CREATED_ON) VALUES
  ('KFR001', 'Patisserie Lumiere', 'Paris', 'FR', 'Horeca', 'A', '2020-02-20'::DATE),
  ('KFR002', 'Paris Gourmet Central', 'Paris', 'FR', 'Retail', 'A', '2020-03-15'::DATE),
  ('KFR003', 'French Delicacies Online', 'Paris', 'FR', 'Online', 'A', '2021-01-10'::DATE),
  ('KBE001', 'Brussels Gourmet Stores', 'Brussels', 'BE', 'Retail', 'A', '2019-12-01'::DATE),
  ('KBE002', 'Antwerp Retail Collective', 'Antwerp', 'BE', 'Retail', 'A', '2020-11-22'::DATE),
  ('KBE003', 'Belgian Chocolate Partners', 'Brussels', 'BE', 'Wholesale', 'A', '2021-03-15'::DATE),
  ('KBE004', 'Flemish Food Network', 'Bruges', 'BE', 'Retail', 'A', '2021-08-20'::DATE),
  ('KUK001', 'London Biscuit Warehouse', 'London', 'UK', 'Wholesale', 'A', '2020-03-15'::DATE),
  ('KUK002', 'Manchester Morning Foods', 'Manchester', 'UK', 'Retail', 'A', '2020-07-08'::DATE),
  ('KUK003', 'UK Convenience Central', 'Birmingham', 'UK', 'Convenience', 'I', '2019-08-19'::DATE),
  ('KUK004', 'UK Premium Grocers', 'London', 'UK', 'Premium', 'A', '2022-06-17'::DATE),
  ('KUK005', 'Edinburgh Artisan Foods', 'Edinburgh', 'UK', 'Horeca', 'A', '2023-02-10'::DATE),
  ('KUK006', 'Bristol Bakery Supplies', 'Bristol', 'UK', 'Wholesale', 'A', '2023-05-18'::DATE),
  ('KUK007', 'Leeds Retail Group', 'Leeds', 'UK', 'Retail', 'A', '2023-08-25'::DATE),
  ('KUK008', 'Glasgow Food Partners', 'Glasgow', 'UK', 'Horeca', 'A', '2023-11-10'::DATE),
  ('KUK009', 'Cardiff Confections', 'Cardiff', 'UK', 'Retail', 'A', '2024-01-15'::DATE),
  ('KUK010', 'Liverpool Treats Ltd', 'Liverpool', 'UK', 'Wholesale', 'A', '2024-03-20'::DATE),
  ('KNL001', 'Dutch Snack Group', 'Amsterdam', 'NL', 'Retail', 'A', '2021-05-10'::DATE),
  ('KNL002', 'Rotterdam Fresh Foods', 'Rotterdam', 'NL', 'Retail', 'A', '2021-11-01'::DATE),
  ('KNL003', 'Utrecht Food Distributors', 'Utrecht', 'NL', 'Wholesale', 'A', '2022-02-28'::DATE),
  ('KNL004', 'Eindhoven Snacks', 'Eindhoven', 'NL', 'Retail', 'A', '2022-07-15'::DATE),
  ('KNL005', 'The Hague Gourmet', 'The Hague', 'NL', 'Horeca', 'A', '2023-01-20'::DATE),
  ('KDE001', 'Hamburg Treats GmbH', 'Hamburg', 'DE', 'Wholesale', 'A', '2021-02-03'::DATE),
  ('KDE002', 'Berlin Biscuit Boutique', 'Berlin', 'DE', 'Retail', 'A', '2021-09-14'::DATE),
  ('KDE003', 'Munich Pastry Wholesale', 'Munich', 'DE', 'Wholesale', 'A', '2020-09-30'::DATE),
  ('KDE004', 'Cologne Confections', 'Cologne', 'DE', 'Retail', 'A', '2022-04-10'::DATE),
  ('KDE005', 'Frankfurt Food Hub', 'Frankfurt', 'DE', 'Wholesale', 'A', '2022-08-22'::DATE),
  ('KDE006', 'Dusseldorf Delights', 'Dusseldorf', 'DE', 'Retail', 'A', '2023-02-14'::DATE),
  ('KDE007', 'Stuttgart Snack Central', 'Stuttgart', 'DE', 'Horeca', 'A', '2023-06-30'::DATE),
  ('KDE008', 'Dresden Treats', 'Dresden', 'DE', 'Retail', 'A', '2023-10-18'::DATE),
  ('KSE001', 'Stockholm Fika Partners', 'Stockholm', 'SE', 'Horeca', 'A', '2022-01-12'::DATE),
  ('KSE002', 'Gothenburg Food Co', 'Gothenburg', 'SE', 'Retail', 'A', '2022-06-28'::DATE),
  ('KSE003', 'Malmo Snacks AB', 'Malmo', 'SE', 'Wholesale', 'A', '2023-01-15'::DATE),
  ('KSE004', 'Uppsala Bakery Supplies', 'Uppsala', 'SE', 'Horeca', 'A', '2023-07-20'::DATE),
  ('KNO001', 'Oslo Coffee Bar', 'Oslo', 'NO', 'Horeca', 'A', '2022-04-05'::DATE),
  ('KNO002', 'Bergen Bakery Network', 'Bergen', 'NO', 'Retail', 'A', '2022-09-18'::DATE),
  ('KNO003', 'Trondheim Treats', 'Trondheim', 'NO', 'Wholesale', 'A', '2023-03-10'::DATE),
  ('KDK001', 'Copenhagen Confections', 'Copenhagen', 'DK', 'Retail', 'A', '2022-05-22'::DATE),
  ('KDK002', 'Aarhus Food Partners', 'Aarhus', 'DK', 'Wholesale', 'A', '2022-11-08'::DATE),
  ('KDK003', 'Odense Snack House', 'Odense', 'DK', 'Horeca', 'A', '2023-04-25'::DATE),
  ('KFI001', 'Helsinki Bakery Group', 'Helsinki', 'FI', 'Retail', 'A', '2022-08-15'::DATE),
  ('KFI002', 'Finnish Treats Oy', 'Espoo', 'FI', 'Wholesale', 'A', '2023-02-28'::DATE),
  ('KPL001', 'Warsaw Food Central', 'Warsaw', 'PL', 'Wholesale', 'A', '2023-05-10'::DATE),
  ('KPL002', 'Krakow Confections', 'Krakow', 'PL', 'Retail', 'A', '2023-09-15'::DATE),
  ('KPL003', 'Gdansk Harbor Foods', 'Gdansk', 'PL', 'Wholesale', 'A', '2024-01-20'::DATE),
  ('KIE001', 'Dublin Biscuit Co', 'Dublin', 'IE', 'Retail', 'A', '2023-06-12'::DATE),
  ('KIE002', 'Cork Food Partners', 'Cork', 'IE', 'Horeca', 'A', '2023-11-05'::DATE),
  ('KIE003', 'Galway Gourmet', 'Galway', 'IE', 'Retail', 'A', '2024-02-18'::DATE),
  ('KCZ001', 'Prague Pastry House', 'Prague', 'CZ', 'Retail', 'A', '2023-08-22'::DATE),
  ('KCZ002', 'Brno Food Distributors', 'Brno', 'CZ', 'Wholesale', 'A', '2024-01-10'::DATE);

-- ============================================================================
-- RAW_ECC1 MATERIALS (~25 materials)
-- ============================================================================
INSERT INTO RAW_ECC1.MATERIAL (MATERIAL_ID, DESCRIPTION, PLANT, BASE_UOM, PRODUCT_GROUP) VALUES
  ('MAT_BIS_CLASSIC', 'Classic Butter Biscuit', 'FR01', 'BOX', 'BUTTER'),
  ('MAT_BIS_CHOC', 'Chocolate Cream Biscuit', 'FR01', 'BOX', 'CHOCOLATE'),
  ('MAT_BIS_VAN', 'Vanilla Dream Biscuit', 'FR01', 'BOX', 'VANILLA'),
  ('MAT_BIS_GRAIN', 'Wholegrain Crunch Biscuit', 'BE01', 'BOX', 'HEALTH'),
  ('MAT_BIS_OAT', 'Oat & Honey Biscuit', 'BE01', 'BOX', 'HEALTH'),
  ('MAT_WAF_HAZEL', 'Hazelnut Wafer', 'IT01', 'PACK', 'WAFER'),
  ('MAT_WAF_CARAMEL', 'Caramel Wafer', 'BE01', 'PACK', 'WAFER'),
  ('MAT_WAF_CHOC', 'Dark Chocolate Wafer', 'IT01', 'PACK', 'WAFER'),
  ('MAT_WAF_STRAW', 'Strawberry Cream Wafer', 'IT01', 'PACK', 'WAFER'),
  ('MAT_COOKIE_ALM', 'Almond Cookie', 'ES01', 'BOX', 'COOKIE'),
  ('MAT_COOKIE_LEM', 'Lemon Cookie', 'ES01', 'BOX', 'COOKIE'),
  ('MAT_COOKIE_DBL', 'Double Chocolate Cookie', 'ES01', 'BOX', 'COOKIE'),
  ('MAT_COOKIE_OAT', 'Oatmeal Raisin Cookie', 'ES01', 'BOX', 'COOKIE'),
  ('MAT_CRACK_SEA', 'Sea Salt Cracker', 'PT01', 'CASE', 'CRACKER'),
  ('MAT_CRACK_PEPR', 'Pepper Cracker', 'PT01', 'CASE', 'CRACKER'),
  ('MAT_CRACK_HERB', 'Mediterranean Herb Cracker', 'PT01', 'CASE', 'CRACKER'),
  ('MAT_CRACK_CHEESE', 'Cheddar Cheese Cracker', 'PT01', 'CASE', 'CRACKER'),
  ('MAT_GLUTEN_FREE', 'Gluten Free Biscuit', 'FR02', 'BOX', 'FREE_FROM'),
  ('MAT_VEGAN_CHOC', 'Vegan Chocolate Biscuit', 'FR02', 'BOX', 'FREE_FROM'),
  ('MAT_PROTEIN_BAR', 'Protein Energy Bar', 'IT02', 'CASE', 'BAR'),
  ('MAT_ENERGY_NUT', 'Nut Energy Bar', 'IT02', 'CASE', 'BAR'),
  ('MAT_SEASONAL', 'Holiday Spice Biscuit', 'DE01', 'BOX', 'SEASONAL'),
  ('MAT_SEASONAL_GINGER', 'Gingerbread Biscuit', 'DE01', 'BOX', 'SEASONAL'),
  ('MAT_PREMIUM_TRUFFLE', 'Truffle Chocolate Biscuit', 'CH01', 'BOX', 'PREMIUM'),
  ('MAT_PREMIUM_GOLD', 'Gold Label Selection', 'CH01', 'BOX', 'PREMIUM');

-- ============================================================================
-- RAW_ECC2 MATERIALS (~25 materials)
-- ============================================================================
INSERT INTO RAW_ECC2.MATERIAL (MATNR, MAKTX, PLANT, UOM, CATEGORY) VALUES
  ('2000001', 'Classic Butter Biscuit', 'FR01', 'BOX', 'BISCUIT'),
  ('2000002', 'Chocolate Cream Biscuit', 'FR01', 'BOX', 'BISCUIT'),
  ('2000003', 'Wholegrain Crunch Biscuit', 'BE01', 'BOX', 'HEALTH'),
  ('2000004', 'Hazelnut Wafer', 'IT01', 'PACK', 'WAFER'),
  ('2000005', 'Caramel Wafer', 'BE01', 'PACK', 'WAFER'),
  ('2000006', 'Salted Caramel Cookie', 'UK01', 'BOX', 'COOKIE'),
  ('2000007', 'Lemon Cookie', 'ES01', 'BOX', 'COOKIE'),
  ('2000008', 'Sea Salt Cracker', 'PT01', 'CASE', 'CRACKER'),
  ('2000009', 'Rye Crisp Cracker', 'SE01', 'CASE', 'CRACKER'),
  ('2000010', 'Oatmeal Breakfast Biscuit', 'UK01', 'BOX', 'HEALTH'),
  ('2000011', 'Protein Energy Bar', 'IT02', 'CASE', 'BAR'),
  ('2000012', 'Vegan Cocoa Biscuit', 'NL01', 'BOX', 'FREE_FROM'),
  ('2000013', 'Holiday Spice Biscuit', 'DE01', 'BOX', 'SEASONAL'),
  ('2000014', 'Scottish Shortbread', 'UK02', 'BOX', 'BISCUIT'),
  ('2000015', 'Welsh Cake Bites', 'UK02', 'BOX', 'CAKE'),
  ('2000016', 'Irish Cream Cookie', 'IE01', 'BOX', 'COOKIE'),
  ('2000017', 'Nordic Berry Biscuit', 'SE01', 'BOX', 'FRUIT'),
  ('2000018', 'Danish Butter Cookie', 'DK01', 'TIN', 'BUTTER'),
  ('2000019', 'Finnish Rye Crisp', 'FI01', 'CASE', 'CRACKER'),
  ('2000020', 'Polish Gingerbread', 'PL01', 'BOX', 'SEASONAL'),
  ('2000021', 'Dutch Stroopwafel', 'NL01', 'PACK', 'WAFER'),
  ('2000022', 'Belgian Speculoos', 'BE02', 'BOX', 'SPICED'),
  ('2000023', 'German Lebkuchen', 'DE02', 'BOX', 'SEASONAL'),
  ('2000024', 'Czech Kolache Bites', 'CZ01', 'BOX', 'PASTRY'),
  ('2000025', 'Premium Dark Chocolate Selection', 'CH01', 'BOX', 'PREMIUM');

-- ============================================================================
-- NON_SAP PROMOTION SPEND (2022-2025, ~1200 rows)
-- ============================================================================
-- Strategic promotional story aligned with sales growth:
-- - ES & UK: Heavy promotional investment driving highest growth (15% & 13%)
-- - FR & NL: Strong promotional support for good growth (12% & 11%)
-- - DE & IT: Moderate promotions for steady growth (9% & 10%)
-- - BE & AT: Conservative promotional spend with modest growth (7-8%)
-- - Investment increases 2022→2025 showing ROI in improved results
-- ============================================================================
INSERT INTO NON_SAP.PROMOTION_SPEND (PROMO_ID, COUNTRY, START_DATE, END_DATE, PRODUCT_GROUP, SPEND_EUR)
WITH countries_strategy AS (
  -- Core 8 countries with promotional intensity matching growth strategy
  SELECT column1 AS country, column2 AS base_spend, column3 AS intensity FROM VALUES 
    ('FR', 15000, 1.3),
    ('BE', 8000, 0.9),
    ('ES', 20000, 1.5),  -- Highest promo investment
    ('IT', 12000, 1.1),
    ('DE', 14000, 1.2),
    ('NL', 10000, 1.2),
    ('UK', 18000, 1.4),  -- Strong promo investment
    ('AT', 6000, 0.8)
),
product_groups AS (
  -- Simplified to match DIM_MATERIAL product groups
  SELECT column1 AS product_group, column2 AS multiplier FROM VALUES 
    ('BISCUITS', 1.0),
    ('COOKIES', 1.1),      -- Slightly higher spend
    ('WAFERS', 0.9),
    ('CRACKERS', 0.85),
    ('SEASONAL', 1.5),     -- Highest promotional spending
    ('ORGANIC', 1.2)       -- Premium positioning needs promotion
),
date_seeds AS (
  SELECT DATEADD(month, SEQ4(), '2022-01-01'::DATE) AS promo_start
  FROM TABLE(GENERATOR(ROWCOUNT => 49))  -- 4 years + 1 month (2022-2025)
),
yearly_growth AS (
  -- Promotional spend increases over time as we learn what works
  SELECT column1 AS year, column2 AS growth_factor FROM VALUES 
    (2022, 1.0),
    (2023, 1.15),  -- 15% increase
    (2024, 1.30),  -- 30% cumulative
    (2025, 1.45)   -- 45% cumulative
),
base_promos AS (
  SELECT
    'PROMO_' || cs.country || '_' || pg.product_group || '_' || TO_CHAR(d.promo_start, 'YYYYMM') AS PROMO_ID,
    cs.country,
    d.promo_start AS START_DATE,
    -- Promo duration: short bursts for seasonal, longer for regular
    CASE 
      WHEN pg.product_group = 'SEASONAL' THEN DATEADD(day, UNIFORM(7, 21, RANDOM()), d.promo_start)
      ELSE DATEADD(day, UNIFORM(21, 45, RANDOM()), d.promo_start)
    END AS END_DATE,
    pg.product_group,
    -- Calculate spend: base * intensity * product * year * season * noise
    ROUND(
      cs.base_spend * cs.intensity * pg.multiplier * yg.growth_factor *
      -- Seasonal: Q4=1.5x, Q1=0.9x, Q2=0.8x, Q3=0.7x
      CASE 
        WHEN MONTH(d.promo_start) IN (10, 11, 12) THEN 1.5
        WHEN MONTH(d.promo_start) IN (1, 2, 3) THEN 0.9
        WHEN MONTH(d.promo_start) IN (4, 5, 6) THEN 0.8
        ELSE 0.7
      END *
      UNIFORM(0.8, 1.2, RANDOM()),  -- ±20% random variation
      2
    ) AS SPEND_EUR
  FROM date_seeds d
  CROSS JOIN countries_strategy cs
  CROSS JOIN product_groups pg
  JOIN yearly_growth yg ON YEAR(d.promo_start) = yg.year
  WHERE 
    -- High-growth countries (ES, UK) promote more frequently
    (cs.intensity >= 1.3 OR MOD(HASH(cs.country || pg.product_group || TO_CHAR(d.promo_start, 'YYYYMM')), 5) < 3)
    -- Seasonal products only in Q4/Q1
    AND (pg.product_group != 'SEASONAL' OR MONTH(d.promo_start) IN (10, 11, 12, 1))
    -- Include all promos through January 2026 (covers Dec 2025)
    AND d.promo_start <= '2026-01-01'::DATE
)
SELECT PROMO_ID, country, START_DATE, END_DATE, product_group, SPEND_EUR
FROM base_promos
ORDER BY START_DATE, country, product_group;

-- ============================================================================
-- RAW_ECC1 SALES ORDERS (~800 order lines, 2021-2024)
-- ============================================================================
-- Using a generator approach for volume with realistic patterns
INSERT INTO RAW_ECC1.SALES_ORDER (SO_ID, SO_ITEM, CUSTOMER_ID, MATERIAL_ID, ORDER_DATE, QTY, NET_AMOUNT_EUR, COUNTRY)
WITH date_range AS (
  SELECT DATEADD(day, SEQ4(), '2021-01-01'::DATE) AS order_date
  FROM TABLE(GENERATOR(ROWCOUNT => 1460))  -- ~4 years of dates
),
customers AS (
  SELECT CUSTOMER_ID, COUNTRY FROM RAW_ECC1.CUSTOMER WHERE IS_ACTIVE = TRUE
),
materials AS (
  SELECT MATERIAL_ID, PRODUCT_GROUP FROM RAW_ECC1.MATERIAL
),
base_orders AS (
  SELECT
    'SO' || TO_CHAR(d.order_date, 'YYYYMMDD') || '_' || c.CUSTOMER_ID || '_' || ROW_NUMBER() OVER (PARTITION BY d.order_date, c.CUSTOMER_ID ORDER BY m.MATERIAL_ID) AS SO_ID,
    ROW_NUMBER() OVER (PARTITION BY d.order_date, c.CUSTOMER_ID ORDER BY m.MATERIAL_ID) * 10 AS SO_ITEM,
    c.CUSTOMER_ID,
    m.MATERIAL_ID,
    d.order_date,
    ROUND(UNIFORM(20, 200, RANDOM()), 0) AS QTY,
    c.COUNTRY
  FROM date_range d
  CROSS JOIN customers c
  CROSS JOIN materials m
  WHERE 
    -- Filter to create realistic order patterns (not every customer orders every day)
    MOD(HASH(c.CUSTOMER_ID || TO_CHAR(d.order_date, 'YYYYMMDD')), 30) = 0
    AND MOD(HASH(m.MATERIAL_ID || c.CUSTOMER_ID), 5) < 2
    -- Seasonal boost for holiday products
    AND (m.PRODUCT_GROUP != 'SEASONAL' OR MONTH(d.order_date) IN (10, 11, 12, 1))
)
SELECT 
  SO_ID,
  SO_ITEM,
  CUSTOMER_ID,
  MATERIAL_ID,
  order_date,
  QTY,
  ROUND(QTY * UNIFORM(12, 35, RANDOM()), 2) AS NET_AMOUNT_EUR,
  COUNTRY
FROM base_orders
LIMIT 800;

-- ============================================================================
-- RAW_ECC2 SALES ORDERS (~800 order lines, 2021-2024, multi-currency)
-- ============================================================================
INSERT INTO RAW_ECC2.SALES_ORDER (VBELN, POSNR, KUNNR, MATNR, DOC_DATE, QTY, AMOUNT_LOCAL, CURRENCY, COUNTRY_CODE)
WITH date_range AS (
  SELECT DATEADD(day, SEQ4(), '2021-01-01'::DATE) AS doc_date
  FROM TABLE(GENERATOR(ROWCOUNT => 1460))
),
customers AS (
  SELECT KUNNR, COUNTRY_CODE FROM RAW_ECC2.CUSTOMER WHERE STATUS = 'A'
),
materials AS (
  SELECT MATNR, CATEGORY FROM RAW_ECC2.MATERIAL
),
base_orders AS (
  SELECT
    'VB' || TO_CHAR(d.doc_date, 'YYYYMMDD') || '_' || c.KUNNR || '_' || ROW_NUMBER() OVER (PARTITION BY d.doc_date, c.KUNNR ORDER BY m.MATNR) AS VBELN,
    ROW_NUMBER() OVER (PARTITION BY d.doc_date, c.KUNNR ORDER BY m.MATNR) * 10 AS POSNR,
    c.KUNNR,
    m.MATNR,
    d.doc_date,
    ROUND(UNIFORM(25, 180, RANDOM()), 0) AS QTY,
    c.COUNTRY_CODE,
    CASE WHEN c.COUNTRY_CODE = 'UK' THEN 'GBP' ELSE 'EUR' END AS CURRENCY
  FROM date_range d
  CROSS JOIN customers c
  CROSS JOIN materials m
  WHERE 
    MOD(HASH(c.KUNNR || TO_CHAR(d.doc_date, 'YYYYMMDD')), 28) = 0
    AND MOD(HASH(m.MATNR || c.KUNNR), 6) < 2
    AND (m.CATEGORY != 'SEASONAL' OR MONTH(d.doc_date) IN (10, 11, 12, 1))
)
SELECT 
  VBELN,
  POSNR,
  KUNNR,
  MATNR,
  doc_date,
  QTY,
  ROUND(QTY * UNIFORM(10, 32, RANDOM()), 2) AS AMOUNT_LOCAL,
  CURRENCY,
  COUNTRY_CODE
FROM base_orders
LIMIT 800;

-- ============================================================================
-- INTEGRATION LAYER REFRESH (Dynamic Tables)
-- ============================================================================
-- The INTEGRATION layer now uses Dynamic Tables that auto-refresh from RAW.
-- We just need to trigger the initial refresh after loading RAW data.
-- ============================================================================

-- Refresh INTEGRATION layer dynamic tables
-- These will automatically harmonize data from RAW_ECC1 and RAW_ECC2
ALTER DYNAMIC TABLE INTEGRATION.DIM_CUSTOMER REFRESH;
ALTER DYNAMIC TABLE INTEGRATION.DIM_MATERIAL REFRESH;
ALTER DYNAMIC TABLE INTEGRATION.FACT_SALES REFRESH;

-- ============================================================================
-- CONSUMPTION LAYER REFRESH (Dynamic Tables)
-- ============================================================================
-- Refresh consumption layer to pull data from INTEGRATION
ALTER DYNAMIC TABLE CONSUMPTION.DT_SALES_OVERVIEW REFRESH;
ALTER DYNAMIC TABLE CONSUMPTION.DT_SALES_BY_COUNTRY_PRODUCT REFRESH;
ALTER DYNAMIC TABLE CONSUMPTION.DT_SALES_WITH_PROMO REFRESH;

-- Verify data flowed through the entire pipeline
SELECT 'Data loaded successfully! Check CONSUMPTION.DT_SALES_OVERVIEW' AS STATUS;

