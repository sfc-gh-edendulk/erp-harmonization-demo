USE ROLE ALPINE_ICED_ROLE;
USE WAREHOUSE ALPINE_ICED_WH;
USE DATABASE ALPINE_ICED;

-- ============================================================================
-- Sample Data: Oracle EBS (North America) + Microsoft D365 (APAC)
-- ============================================================================

-- ============================================================================
-- ORACLE EBS CUSTOMERS (~30 customers across US, CA, MX)
-- ============================================================================
INSERT INTO RAW_ORACLE_EBS.HZ_CUST_ACCOUNTS
    (CUST_ACCOUNT_ID, ACCOUNT_NUMBER, ACCOUNT_NAME, CITY, STATE_PROVINCE, COUNTRY, CUSTOMER_CLASS, ACCOUNT_STATUS, CURRENCY_CODE, CREATION_DATE)
VALUES
    (10001, 'ACC-US-001', 'New York Gourmet Bakeries', 'New York', 'NY', 'US', 'RETAIL', 'A', 'USD', '2020-03-15 10:30:00'),
    (10002, 'ACC-US-002', 'Chicago Biscuit Distributors', 'Chicago', 'IL', 'US', 'WHOLESALE', 'A', 'USD', '2020-05-22 09:15:00'),
    (10003, 'ACC-US-003', 'LA Snack Corporation', 'Los Angeles', 'CA', 'US', 'RETAIL', 'A', 'USD', '2020-08-10 14:00:00'),
    (10004, 'ACC-US-004', 'Texas Cookie Company', 'Houston', 'TX', 'US', 'WHOLESALE', 'A', 'USD', '2020-11-18 11:45:00'),
    (10005, 'ACC-US-005', 'Seattle Coffee & Bakes', 'Seattle', 'WA', 'US', 'HORECA', 'A', 'USD', '2021-01-25 08:30:00'),
    (10006, 'ACC-US-006', 'Miami Beach Treats', 'Miami', 'FL', 'US', 'RETAIL', 'A', 'USD', '2021-04-12 10:00:00'),
    (10007, 'ACC-US-007', 'Boston Harbor Foods', 'Boston', 'MA', 'US', 'WHOLESALE', 'A', 'USD', '2021-07-08 13:20:00'),
    (10008, 'ACC-US-008', 'San Francisco Artisan Bakes', 'San Francisco', 'CA', 'US', 'HORECA', 'A', 'USD', '2021-09-30 15:45:00'),
    (10009, 'ACC-US-009', 'Denver Mountain Snacks', 'Denver', 'CO', 'US', 'RETAIL', 'A', 'USD', '2022-02-14 09:00:00'),
    (10010, 'ACC-US-010', 'Atlanta Food Network', 'Atlanta', 'GA', 'US', 'WHOLESALE', 'A', 'USD', '2022-05-20 11:30:00'),
    (10011, 'ACC-CA-001', 'Toronto Biscuit House', 'Toronto', 'ON', 'CA', 'RETAIL', 'A', 'CAD', '2020-04-18 10:15:00'),
    (10012, 'ACC-CA-002', 'Vancouver Pacific Foods', 'Vancouver', 'BC', 'CA', 'WHOLESALE', 'A', 'CAD', '2020-09-05 14:30:00'),
    (10013, 'ACC-CA-003', 'Montreal Patisserie Group', 'Montreal', 'QC', 'CA', 'HORECA', 'A', 'CAD', '2021-02-22 08:45:00'),
    (10014, 'ACC-CA-004', 'Calgary Western Treats', 'Calgary', 'AB', 'CA', 'RETAIL', 'A', 'CAD', '2021-06-15 12:00:00'),
    (10015, 'ACC-CA-005', 'Ottawa Capital Snacks', 'Ottawa', 'ON', 'CA', 'WHOLESALE', 'A', 'CAD', '2022-01-10 09:30:00'),
    (10016, 'ACC-MX-001', 'Mexico City Dulces SA', 'Mexico City', 'CDMX', 'MX', 'RETAIL', 'A', 'MXN', '2021-03-08 10:00:00'),
    (10017, 'ACC-MX-002', 'Guadalajara Food Partners', 'Guadalajara', 'JAL', 'MX', 'WHOLESALE', 'A', 'MXN', '2021-08-22 11:15:00'),
    (10018, 'ACC-MX-003', 'Monterrey Snack Central', 'Monterrey', 'NL', 'MX', 'RETAIL', 'A', 'MXN', '2022-01-30 14:00:00'),
    (10019, 'ACC-MX-004', 'Cancun Resort Foods', 'Cancun', 'QR', 'MX', 'HORECA', 'A', 'MXN', '2022-06-15 08:30:00'),
    (10020, 'ACC-MX-005', 'Puebla Panaderia Group', 'Puebla', 'PUE', 'MX', 'WHOLESALE', 'A', 'MXN', '2022-11-20 10:45:00'),
    (10021, 'ACC-US-011', 'Philadelphia Cream Bakes', 'Philadelphia', 'PA', 'US', 'RETAIL', 'A', 'USD', '2022-08-14 09:00:00'),
    (10022, 'ACC-US-012', 'Portland Organic Treats', 'Portland', 'OR', 'US', 'HORECA', 'A', 'USD', '2023-01-18 11:30:00'),
    (10023, 'ACC-US-013', 'Nashville Cookie Bar', 'Nashville', 'TN', 'US', 'HORECA', 'A', 'USD', '2023-04-22 13:15:00'),
    (10024, 'ACC-US-014', 'Detroit Motor City Snacks', 'Detroit', 'MI', 'US', 'WHOLESALE', 'A', 'USD', '2023-07-10 08:45:00'),
    (10025, 'ACC-CA-006', 'Edmonton Prairie Bakes', 'Edmonton', 'AB', 'CA', 'RETAIL', 'A', 'CAD', '2023-03-05 10:00:00'),
    (10026, 'ACC-US-015', 'Alpine Bakes USA', 'New York', 'NY', 'US', 'RETAIL', 'A', 'USD', '2019-06-01 09:00:00'),
    (10027, 'ACC-CA-007', 'Alpine Bakes Canada', 'Toronto', 'ON', 'CA', 'RETAIL', 'A', 'CAD', '2019-06-01 09:00:00'),
    (10028, 'ACC-US-016', 'Patisserie Lumiere NYC', 'New York', 'NY', 'US', 'HORECA', 'A', 'USD', '2022-03-15 10:30:00'),
    (10029, 'ACC-US-017', 'Munich Pastry US Import', 'Chicago', 'IL', 'US', 'WHOLESALE', 'A', 'USD', '2022-09-20 14:15:00'),
    (10030, 'ACC-MX-006', 'Tijuana Border Foods', 'Tijuana', 'BCN', 'MX', 'WHOLESALE', 'A', 'MXN', '2023-05-12 11:00:00');

-- ============================================================================
-- ORACLE EBS MATERIALS (~20 items)
-- ============================================================================
INSERT INTO RAW_ORACLE_EBS.MTL_SYSTEM_ITEMS_B
    (INVENTORY_ITEM_ID, SEGMENT1, DESCRIPTION, ORGANIZATION_CODE, PRIMARY_UOM_CODE, ITEM_CATALOG_GROUP)
VALUES
    (5001, 'BIS-BUTTER-CL', 'Butter Cookie Classic', 'US01', 'CS', 'COOKIE'),
    (5002, 'BIS-CHOC-CR', 'Chocolate Cream Cookie', 'US01', 'CS', 'COOKIE'),
    (5003, 'BIS-VAN-DR', 'Vanilla Dream Cookie', 'US01', 'CS', 'COOKIE'),
    (5004, 'WAF-HAZEL', 'Hazelnut Wafer Bar', 'US01', 'PK', 'WAFER'),
    (5005, 'WAF-CARAMEL', 'Caramel Crunch Wafer', 'US01', 'PK', 'WAFER'),
    (5006, 'CRK-SEASALT', 'Sea Salt Cracker', 'US02', 'CS', 'CRACKER'),
    (5007, 'CRK-HERB', 'Herb & Garlic Cracker', 'US02', 'CS', 'CRACKER'),
    (5008, 'BAR-PROTEIN', 'Protein Power Bar', 'US02', 'CS', 'BAR'),
    (5009, 'BAR-NUT', 'Mixed Nut Energy Bar', 'US02', 'CS', 'BAR'),
    (5010, 'ORG-GF-BIS', 'Gluten Free Organic Biscuit', 'CA01', 'CS', 'ORGANIC'),
    (5011, 'ORG-VEG-CHO', 'Vegan Chocolate Cookie', 'CA01', 'CS', 'ORGANIC'),
    (5012, 'SEA-GINGER', 'Gingerbread Holiday Cookie', 'US01', 'CS', 'SEASONAL'),
    (5013, 'SEA-PUMPKIN', 'Pumpkin Spice Cookie', 'US01', 'CS', 'SEASONAL'),
    (5014, 'PRE-TRUFFLE', 'Belgian Truffle Biscuit', 'US01', 'CS', 'PREMIUM'),
    (5015, 'PRE-GOLD', 'Gold Collection Assortment', 'US01', 'CS', 'PREMIUM'),
    (5016, 'CK-DBL-CHOC', 'Double Chocolate Chunk Cookie', 'MX01', 'CS', 'COOKIE'),
    (5017, 'CK-OATMEAL', 'Oatmeal Raisin Cookie', 'MX01', 'CS', 'COOKIE'),
    (5018, 'WAF-STRAW', 'Strawberry Cream Wafer', 'CA01', 'PK', 'WAFER'),
    (5019, 'CRK-CHEESE', 'Cheddar Cracker Bites', 'US02', 'CS', 'CRACKER'),
    (5020, 'BAR-CHOC-NUT', 'Chocolate Hazelnut Bar', 'CA01', 'CS', 'BAR');

-- ============================================================================
-- D365 CUSTOMERS (~30 customers across JP, AU, SG, IN, KR)
-- ============================================================================
INSERT INTO RAW_D365.CustTable
    (AccountNum, Name, City, Country, CustGroup, Currency, Blocked, CreatedDate)
VALUES
    ('CUST-JP-001', 'Tokyo Confectionery Co Ltd', 'Tokyo', 'JP', 'Retail', 'JPY', 0, '2021-01-15'),
    ('CUST-JP-002', 'Osaka Sweet Partners KK', 'Osaka', 'JP', 'Wholesale', 'JPY', 0, '2021-04-22'),
    ('CUST-JP-003', 'Kyoto Traditional Bakes', 'Kyoto', 'JP', 'Horeca', 'JPY', 0, '2021-08-10'),
    ('CUST-JP-004', 'Nagoya Food Distribution', 'Nagoya', 'JP', 'Wholesale', 'JPY', 0, '2022-01-18'),
    ('CUST-JP-005', 'Sapporo Snow Treats', 'Sapporo', 'JP', 'Retail', 'JPY', 0, '2022-05-30'),
    ('CUST-JP-006', 'Yokohama Bay Sweets', 'Yokohama', 'JP', 'Retail', 'JPY', 0, '2022-09-14'),
    ('CUST-AU-001', 'Sydney Biscuit Importers', 'Sydney', 'AU', 'Wholesale', 'AUD', 0, '2021-02-20'),
    ('CUST-AU-002', 'Melbourne Cookie Collective', 'Melbourne', 'AU', 'Retail', 'AUD', 0, '2021-06-08'),
    ('CUST-AU-003', 'Brisbane Tropical Treats', 'Brisbane', 'AU', 'Retail', 'AUD', 0, '2021-10-25'),
    ('CUST-AU-004', 'Perth Outback Snacks', 'Perth', 'AU', 'Wholesale', 'AUD', 0, '2022-03-12'),
    ('CUST-AU-005', 'Adelaide Artisan Foods', 'Adelaide', 'AU', 'Horeca', 'AUD', 0, '2022-07-20'),
    ('CUST-SG-001', 'Singapore Gourmet Trading', 'Singapore', 'SG', 'Wholesale', 'SGD', 0, '2021-03-18'),
    ('CUST-SG-002', 'Marina Bay Food Supplies', 'Singapore', 'SG', 'Retail', 'SGD', 0, '2021-09-05'),
    ('CUST-SG-003', 'Changi Airport Retail', 'Singapore', 'SG', 'Travel', 'SGD', 0, '2022-01-22'),
    ('CUST-IN-001', 'Mumbai Biscuit Bazaar', 'Mumbai', 'IN', 'Wholesale', 'INR', 0, '2021-05-10'),
    ('CUST-IN-002', 'Delhi Premium Foods', 'Delhi', 'IN', 'Retail', 'INR', 0, '2021-11-18'),
    ('CUST-IN-003', 'Bangalore Tech Park Snacks', 'Bangalore', 'IN', 'Horeca', 'INR', 0, '2022-04-05'),
    ('CUST-IN-004', 'Chennai Confectionery House', 'Chennai', 'IN', 'Retail', 'INR', 0, '2022-08-22'),
    ('CUST-IN-005', 'Hyderabad Food Network', 'Hyderabad', 'IN', 'Wholesale', 'INR', 0, '2023-01-10'),
    ('CUST-KR-001', 'Seoul Bakery Partners', 'Seoul', 'KR', 'Retail', 'KRW', 0, '2021-07-15'),
    ('CUST-KR-002', 'Busan Harbor Foods', 'Busan', 'KR', 'Wholesale', 'KRW', 0, '2022-02-28'),
    ('CUST-KR-003', 'Incheon Airport Duty Free', 'Incheon', 'KR', 'Travel', 'KRW', 0, '2022-06-14'),
    ('CUST-KR-004', 'Daegu Snack House', 'Daegu', 'KR', 'Retail', 'KRW', 0, '2023-03-20'),
    ('CUST-AU-006', 'Gold Coast Resort Foods', 'Gold Coast', 'AU', 'Horeca', 'AUD', 0, '2023-05-08'),
    ('CUST-JP-007', 'Fukuoka Island Treats', 'Fukuoka', 'JP', 'Retail', 'JPY', 0, '2023-02-14'),
    ('CUST-SG-004', 'Sentosa Island Snacks', 'Singapore', 'SG', 'Horeca', 'SGD', 0, '2023-04-18'),
    ('CUST-IN-006', 'Kolkata Sweet Corner', 'Kolkata', 'IN', 'Retail', 'INR', 0, '2023-06-22'),
    ('CUST-KR-005', 'Jeju Island Confections', 'Jeju', 'KR', 'Horeca', 'KRW', 0, '2023-08-10'),
    ('CUST-AU-007', 'Canberra Government Supplies', 'Canberra', 'AU', 'Wholesale', 'AUD', 0, '2023-10-05'),
    ('CUST-JP-008', 'Hiroshima Peace Bakery', 'Hiroshima', 'JP', 'Horeca', 'JPY', 0, '2023-11-20');

-- ============================================================================
-- D365 MATERIALS (~20 items with APAC-influenced naming)
-- ============================================================================
INSERT INTO RAW_D365.InventTable
    (ItemId, ItemName, ItemGroupId, UnitId)
VALUES
    ('ITM-001', 'Classic Butter Biscuit', 'BISCUIT', 'BOX'),
    ('ITM-002', 'Chocolate Cream Biscuit', 'BISCUIT', 'BOX'),
    ('ITM-003', 'Matcha Green Tea Cookie', 'COOKIE', 'BOX'),
    ('ITM-004', 'Hazelnut Wafer Stick', 'WAFER', 'PACK'),
    ('ITM-005', 'Caramel Wafer Bar', 'WAFER', 'PACK'),
    ('ITM-006', 'Rice Cracker Sea Salt', 'CRACKER', 'CASE'),
    ('ITM-007', 'Wasabi Rice Cracker', 'CRACKER', 'CASE'),
    ('ITM-008', 'Red Bean Biscuit', 'BISCUIT', 'BOX'),
    ('ITM-009', 'Coconut Pandan Cookie', 'COOKIE', 'BOX'),
    ('ITM-010', 'Mango Cream Wafer', 'WAFER', 'PACK'),
    ('ITM-011', 'Turmeric Spice Biscuit', 'HEALTH', 'BOX'),
    ('ITM-012', 'Protein Energy Bar', 'BAR', 'CASE'),
    ('ITM-013', 'Vegan Dark Chocolate Biscuit', 'ORGANIC', 'BOX'),
    ('ITM-014', 'Sakura Festival Cookie', 'SEASONAL', 'TIN'),
    ('ITM-015', 'Lunar New Year Assortment', 'SEASONAL', 'TIN'),
    ('ITM-016', 'Premium Gold Selection', 'PREMIUM', 'BOX'),
    ('ITM-017', 'Oatmeal Digestive Biscuit', 'HEALTH', 'BOX'),
    ('ITM-018', 'Korean Honey Cookie', 'COOKIE', 'BOX'),
    ('ITM-019', 'Gluten Free Almond Biscuit', 'ORGANIC', 'BOX'),
    ('ITM-020', 'Truffle Chocolate Biscuit', 'PREMIUM', 'BOX');

-- ============================================================================
-- ORACLE EBS SALES ORDERS (~600 lines, 2022-2024)
-- ============================================================================
INSERT INTO RAW_ORACLE_EBS.OE_ORDER_LINES_ALL
    (LINE_ID, HEADER_ID, CUST_ACCOUNT_ID, INVENTORY_ITEM_ID, ORDER_DATE, ORDERED_QUANTITY, UNIT_SELLING_PRICE, CURRENCY_CODE, SHIP_TO_COUNTRY, LINE_STATUS)
WITH date_range AS (
    SELECT DATEADD(day, SEQ4(), '2022-01-01'::DATE) AS order_date
    FROM TABLE(GENERATOR(ROWCOUNT => 1095))
),
customers AS (
    SELECT CUST_ACCOUNT_ID, COUNTRY, CURRENCY_CODE
    FROM RAW_ORACLE_EBS.HZ_CUST_ACCOUNTS WHERE ACCOUNT_STATUS = 'A'
),
materials AS (
    SELECT INVENTORY_ITEM_ID, ITEM_CATALOG_GROUP
    FROM RAW_ORACLE_EBS.MTL_SYSTEM_ITEMS_B
),
base_orders AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY d.order_date, c.CUST_ACCOUNT_ID, m.INVENTORY_ITEM_ID) + 200000 AS LINE_ID,
        FLOOR(ROW_NUMBER() OVER (ORDER BY d.order_date, c.CUST_ACCOUNT_ID) / 3) + 100000 AS HEADER_ID,
        c.CUST_ACCOUNT_ID,
        m.INVENTORY_ITEM_ID,
        d.order_date,
        ROUND(UNIFORM(10, 150, RANDOM()), 0) AS ORDERED_QUANTITY,
        c.CURRENCY_CODE,
        c.COUNTRY AS SHIP_TO_COUNTRY
    FROM date_range d
    CROSS JOIN customers c
    CROSS JOIN materials m
    WHERE
        MOD(HASH(c.CUST_ACCOUNT_ID || TO_CHAR(d.order_date, 'YYYYMMDD')), 35) = 0
        AND MOD(HASH(m.INVENTORY_ITEM_ID || c.CUST_ACCOUNT_ID), 5) < 2
        AND (m.ITEM_CATALOG_GROUP != 'SEASONAL' OR MONTH(d.order_date) IN (10, 11, 12, 1))
)
SELECT
    LINE_ID,
    HEADER_ID,
    CUST_ACCOUNT_ID,
    INVENTORY_ITEM_ID,
    order_date,
    ORDERED_QUANTITY,
    ROUND(ORDERED_QUANTITY * UNIFORM(8, 28, RANDOM()), 2) AS UNIT_SELLING_PRICE,
    CURRENCY_CODE,
    SHIP_TO_COUNTRY,
    'CLOSED' AS LINE_STATUS
FROM base_orders
LIMIT 600;

-- ============================================================================
-- D365 SALES LINES (~600 lines, 2022-2024, multi-currency APAC)
-- ============================================================================
INSERT INTO RAW_D365.SalesLine
    (SalesId, LineNum, AccountNum, ItemId, SalesDate, SalesQty, LineAmount, CurrencyCode, DeliveryCountry, SalesStatus)
WITH date_range AS (
    SELECT DATEADD(day, SEQ4(), '2022-01-01'::DATE) AS sales_date
    FROM TABLE(GENERATOR(ROWCOUNT => 1095))
),
customers AS (
    SELECT AccountNum, Country, Currency
    FROM RAW_D365.CustTable WHERE Blocked = 0
),
materials AS (
    SELECT ItemId, ItemGroupId
    FROM RAW_D365.InventTable
),
base_orders AS (
    SELECT
        'SO-' || TO_CHAR(d.sales_date, 'YYYYMMDD') || '-' || c.AccountNum || '-' ||
            ROW_NUMBER() OVER (PARTITION BY d.sales_date, c.AccountNum ORDER BY m.ItemId) AS SalesId,
        ROW_NUMBER() OVER (PARTITION BY d.sales_date, c.AccountNum ORDER BY m.ItemId) AS LineNum,
        c.AccountNum,
        m.ItemId,
        d.sales_date,
        ROUND(UNIFORM(10, 120, RANDOM()), 0) AS SalesQty,
        c.Currency AS CurrencyCode,
        c.Country AS DeliveryCountry
    FROM date_range d
    CROSS JOIN customers c
    CROSS JOIN materials m
    WHERE
        MOD(HASH(c.AccountNum || TO_CHAR(d.sales_date, 'YYYYMMDD')), 32) = 0
        AND MOD(HASH(m.ItemId || c.AccountNum), 5) < 2
        AND (m.ItemGroupId != 'SEASONAL' OR MONTH(d.sales_date) IN (10, 11, 12, 1, 2))
)
SELECT
    SalesId,
    LineNum,
    AccountNum,
    ItemId,
    sales_date,
    SalesQty,
    CASE
        WHEN CurrencyCode = 'JPY' THEN ROUND(SalesQty * UNIFORM(800, 3500, RANDOM()), 0)
        WHEN CurrencyCode = 'KRW' THEN ROUND(SalesQty * UNIFORM(8000, 35000, RANDOM()), 0)
        WHEN CurrencyCode = 'INR' THEN ROUND(SalesQty * UNIFORM(500, 2500, RANDOM()), 0)
        WHEN CurrencyCode = 'AUD' THEN ROUND(SalesQty * UNIFORM(10, 30, RANDOM()), 2)
        WHEN CurrencyCode = 'SGD' THEN ROUND(SalesQty * UNIFORM(10, 30, RANDOM()), 2)
        ELSE ROUND(SalesQty * UNIFORM(10, 28, RANDOM()), 2)
    END AS LineAmount,
    CurrencyCode,
    DeliveryCountry,
    3 AS SalesStatus
FROM base_orders
LIMIT 600;

-- ============================================================================
-- Verify loaded data
-- ============================================================================
SELECT 'Oracle EBS Customers' AS dataset, COUNT(*) AS row_count FROM RAW_ORACLE_EBS.HZ_CUST_ACCOUNTS
UNION ALL SELECT 'Oracle EBS Materials', COUNT(*) FROM RAW_ORACLE_EBS.MTL_SYSTEM_ITEMS_B
UNION ALL SELECT 'Oracle EBS Sales', COUNT(*) FROM RAW_ORACLE_EBS.OE_ORDER_LINES_ALL
UNION ALL SELECT 'D365 Customers', COUNT(*) FROM RAW_D365.CustTable
UNION ALL SELECT 'D365 Materials', COUNT(*) FROM RAW_D365.InventTable
UNION ALL SELECT 'D365 Sales', COUNT(*) FROM RAW_D365.SalesLine;
