USE ROLE SS_ADMIN_ROLE;
USE WAREHOUSE COMPUTE_WH;
USE DATABASE ALPINE_ICED;

-- ============================================================================
-- S&OP Extension: Sample Data with Full Lot Traceability
-- ============================================================================
-- Creates a consistent chain: Supplier -> PO (lot) -> Work Order -> Finished Good -> Sales
-- Covers ECC1 (Southern Europe) and ECC2 (Northern Europe) primarily,
-- with lighter data for Oracle EBS and D365.
-- ============================================================================

-- ============================================================================
-- SECTION 1: SUPPLIERS (ECC1 - 8 suppliers, Southern Europe focus)
-- ============================================================================
USE SCHEMA RAW_ECC1;
TRUNCATE TABLE SUPPLIER;

INSERT INTO SUPPLIER (LIFNR, NAME, CITY, COUNTRY, SUPPLIER_GROUP, MATERIAL_CATEGORY, IS_ACTIVE, CREATED_AT) VALUES
    ('SUP_FR_FLOUR01', 'Moulins de France', 'Chartres', 'FR', 'STRATEGIC', 'FLOUR', TRUE, '2018-03-15 08:00:00'),
    ('SUP_FR_SUGAR01', 'Sucres & Denrees', 'Paris', 'FR', 'STRATEGIC', 'SUGAR', TRUE, '2018-04-20 09:00:00'),
    ('SUP_BE_BUTTER01', 'Corman Dairy', 'Goé', 'BE', 'STRATEGIC', 'DAIRY', TRUE, '2018-06-10 10:00:00'),
    ('SUP_IT_COCOA01', 'Icam Cioccolato', 'Lecco', 'IT', 'PREFERRED', 'COCOA', TRUE, '2019-01-15 08:30:00'),
    ('SUP_DE_FLAVOR01', 'Symrise AG', 'Holzminden', 'DE', 'PREFERRED', 'FLAVORING', TRUE, '2019-03-22 09:15:00'),
    ('SUP_ES_NUTS01', 'Borges Agricultural', 'Reus', 'ES', 'APPROVED', 'NUTS', TRUE, '2019-07-18 11:00:00'),
    ('SUP_PT_SALT01', 'Sal Marim', 'Aveiro', 'PT', 'APPROVED', 'SEASONING', TRUE, '2020-02-10 08:45:00'),
    ('SUP_CH_CHOC01', 'Barry Callebaut', 'Zurich', 'CH', 'STRATEGIC', 'CHOCOLATE', TRUE, '2018-01-20 10:30:00');

-- ============================================================================
-- SECTION 2: RAW MATERIALS (ECC1 - 20 raw materials)
-- ============================================================================
TRUNCATE TABLE RAW_MATERIAL;

INSERT INTO RAW_MATERIAL (MATNR, DESCRIPTION, MATERIAL_TYPE, BASE_UOM, MATERIAL_CATEGORY, SHELF_LIFE_DAYS, STORAGE_TEMP) VALUES
    ('RM_FLOUR_T55', 'Wheat Flour Type T55', 'RAW', 'KG', 'FLOUR', 365, 'AMBIENT'),
    ('RM_FLOUR_T65', 'Wheat Flour Type T65', 'RAW', 'KG', 'FLOUR', 365, 'AMBIENT'),
    ('RM_FLOUR_WG', 'Wholegrain Wheat Flour', 'RAW', 'KG', 'FLOUR', 270, 'AMBIENT'),
    ('RM_FLOUR_OAT', 'Oat Flour', 'RAW', 'KG', 'FLOUR', 240, 'AMBIENT'),
    ('RM_SUGAR_WHITE', 'White Granulated Sugar', 'RAW', 'KG', 'SUGAR', 730, 'AMBIENT'),
    ('RM_SUGAR_BROWN', 'Brown Muscovado Sugar', 'RAW', 'KG', 'SUGAR', 550, 'AMBIENT'),
    ('RM_SUGAR_POWDER', 'Powdered Sugar', 'RAW', 'KG', 'SUGAR', 730, 'AMBIENT'),
    ('RM_BUTTER_82', 'Alpine Butter 82% Fat', 'RAW', 'KG', 'DAIRY', 90, 'COLD_2_8C'),
    ('RM_BUTTER_VEGAN', 'Vegan Margarine Block', 'RAW', 'KG', 'DAIRY', 180, 'COLD_2_8C'),
    ('RM_COCOA_POWDER', 'Dutch Process Cocoa Powder', 'RAW', 'KG', 'COCOA', 730, 'AMBIENT'),
    ('RM_COCOA_DARK', 'Dark Couverture 70%', 'RAW', 'KG', 'CHOCOLATE', 365, 'COOL_15_18C'),
    ('RM_COCOA_MILK', 'Milk Couverture 35%', 'RAW', 'KG', 'CHOCOLATE', 365, 'COOL_15_18C'),
    ('RM_VANILLA_EXT', 'Madagascar Vanilla Extract', 'RAW', 'L', 'FLAVORING', 730, 'AMBIENT'),
    ('RM_LEMON_OIL', 'Cold-Pressed Lemon Oil', 'RAW', 'L', 'FLAVORING', 365, 'COOL_15_18C'),
    ('RM_ALMOND_WHOLE', 'Whole Almonds', 'RAW', 'KG', 'NUTS', 365, 'AMBIENT'),
    ('RM_HAZELNUT', 'Roasted Hazelnuts', 'RAW', 'KG', 'NUTS', 270, 'AMBIENT'),
    ('RM_SALT_SEA', 'Fine Sea Salt', 'RAW', 'KG', 'SEASONING', 1825, 'AMBIENT'),
    ('RM_EGGS_POWDER', 'Pasteurized Egg Powder', 'RAW', 'KG', 'EGGS', 365, 'AMBIENT'),
    ('RM_BAKING_SODA', 'Sodium Bicarbonate', 'RAW', 'KG', 'LEAVENING', 1095, 'AMBIENT'),
    ('RM_GINGER_GRD', 'Ground Ginger', 'RAW', 'KG', 'SPICE', 730, 'AMBIENT');

-- ============================================================================
-- SECTION 3: BILL OF MATERIALS (ECC1 - recipes for finished goods)
-- ============================================================================
TRUNCATE TABLE BOM;

INSERT INTO BOM (STLNR, PARENT_MATERIAL, COMPONENT_MATERIAL, QTY_PER_UNIT, UOM, VALID_FROM) VALUES
    ('BOM_001', 'MAT_BIS_CLASSIC', 'RM_FLOUR_T55', 0.350, 'KG', '2020-01-01'),
    ('BOM_002', 'MAT_BIS_CLASSIC', 'RM_BUTTER_82', 0.180, 'KG', '2020-01-01'),
    ('BOM_003', 'MAT_BIS_CLASSIC', 'RM_SUGAR_WHITE', 0.120, 'KG', '2020-01-01'),
    ('BOM_004', 'MAT_BIS_CLASSIC', 'RM_EGGS_POWDER', 0.050, 'KG', '2020-01-01'),
    ('BOM_005', 'MAT_BIS_CLASSIC', 'RM_SALT_SEA', 0.005, 'KG', '2020-01-01'),
    ('BOM_006', 'MAT_BIS_CLASSIC', 'RM_BAKING_SODA', 0.003, 'KG', '2020-01-01'),

    ('BOM_010', 'MAT_BIS_CHOC', 'RM_FLOUR_T55', 0.300, 'KG', '2020-01-01'),
    ('BOM_011', 'MAT_BIS_CHOC', 'RM_BUTTER_82', 0.160, 'KG', '2020-01-01'),
    ('BOM_012', 'MAT_BIS_CHOC', 'RM_SUGAR_WHITE', 0.130, 'KG', '2020-01-01'),
    ('BOM_013', 'MAT_BIS_CHOC', 'RM_COCOA_POWDER', 0.080, 'KG', '2020-01-01'),
    ('BOM_014', 'MAT_BIS_CHOC', 'RM_COCOA_DARK', 0.060, 'KG', '2020-01-01'),
    ('BOM_015', 'MAT_BIS_CHOC', 'RM_EGGS_POWDER', 0.045, 'KG', '2020-01-01'),

    ('BOM_020', 'MAT_BIS_VAN', 'RM_FLOUR_T55', 0.340, 'KG', '2020-01-01'),
    ('BOM_021', 'MAT_BIS_VAN', 'RM_BUTTER_82', 0.175, 'KG', '2020-01-01'),
    ('BOM_022', 'MAT_BIS_VAN', 'RM_SUGAR_WHITE', 0.125, 'KG', '2020-01-01'),
    ('BOM_023', 'MAT_BIS_VAN', 'RM_VANILLA_EXT', 0.015, 'L', '2020-01-01'),
    ('BOM_024', 'MAT_BIS_VAN', 'RM_EGGS_POWDER', 0.048, 'KG', '2020-01-01'),

    ('BOM_030', 'MAT_BIS_GRAIN', 'RM_FLOUR_WG', 0.400, 'KG', '2020-01-01'),
    ('BOM_031', 'MAT_BIS_GRAIN', 'RM_BUTTER_82', 0.100, 'KG', '2020-01-01'),
    ('BOM_032', 'MAT_BIS_GRAIN', 'RM_SUGAR_BROWN', 0.080, 'KG', '2020-01-01'),
    ('BOM_033', 'MAT_BIS_GRAIN', 'RM_BAKING_SODA', 0.004, 'KG', '2020-01-01'),

    ('BOM_040', 'MAT_WAF_HAZEL', 'RM_FLOUR_T55', 0.250, 'KG', '2020-01-01'),
    ('BOM_041', 'MAT_WAF_HAZEL', 'RM_SUGAR_WHITE', 0.150, 'KG', '2020-01-01'),
    ('BOM_042', 'MAT_WAF_HAZEL', 'RM_HAZELNUT', 0.120, 'KG', '2020-01-01'),
    ('BOM_043', 'MAT_WAF_HAZEL', 'RM_COCOA_MILK', 0.080, 'KG', '2020-01-01'),

    ('BOM_050', 'MAT_COOKIE_ALM', 'RM_FLOUR_T65', 0.280, 'KG', '2020-01-01'),
    ('BOM_051', 'MAT_COOKIE_ALM', 'RM_BUTTER_82', 0.150, 'KG', '2020-01-01'),
    ('BOM_052', 'MAT_COOKIE_ALM', 'RM_SUGAR_WHITE', 0.110, 'KG', '2020-01-01'),
    ('BOM_053', 'MAT_COOKIE_ALM', 'RM_ALMOND_WHOLE', 0.150, 'KG', '2020-01-01'),

    ('BOM_060', 'MAT_COOKIE_LEM', 'RM_FLOUR_T65', 0.300, 'KG', '2020-01-01'),
    ('BOM_061', 'MAT_COOKIE_LEM', 'RM_BUTTER_82', 0.140, 'KG', '2020-01-01'),
    ('BOM_062', 'MAT_COOKIE_LEM', 'RM_SUGAR_POWDER', 0.130, 'KG', '2020-01-01'),
    ('BOM_063', 'MAT_COOKIE_LEM', 'RM_LEMON_OIL', 0.008, 'L', '2020-01-01'),

    ('BOM_070', 'MAT_CRACK_SEA', 'RM_FLOUR_T55', 0.450, 'KG', '2020-01-01'),
    ('BOM_071', 'MAT_CRACK_SEA', 'RM_SALT_SEA', 0.025, 'KG', '2020-01-01'),
    ('BOM_072', 'MAT_CRACK_SEA', 'RM_BAKING_SODA', 0.005, 'KG', '2020-01-01'),

    ('BOM_080', 'MAT_SEASONAL', 'RM_FLOUR_T55', 0.320, 'KG', '2020-01-01'),
    ('BOM_081', 'MAT_SEASONAL', 'RM_BUTTER_82', 0.160, 'KG', '2020-01-01'),
    ('BOM_082', 'MAT_SEASONAL', 'RM_SUGAR_BROWN', 0.100, 'KG', '2020-01-01'),
    ('BOM_083', 'MAT_SEASONAL', 'RM_GINGER_GRD', 0.020, 'KG', '2020-01-01'),

    ('BOM_090', 'MAT_VEGAN_CHOC', 'RM_FLOUR_T55', 0.310, 'KG', '2021-01-01'),
    ('BOM_091', 'MAT_VEGAN_CHOC', 'RM_BUTTER_VEGAN', 0.170, 'KG', '2021-01-01'),
    ('BOM_092', 'MAT_VEGAN_CHOC', 'RM_SUGAR_WHITE', 0.120, 'KG', '2021-01-01'),
    ('BOM_093', 'MAT_VEGAN_CHOC', 'RM_COCOA_DARK', 0.090, 'KG', '2021-01-01'),

    ('BOM_100', 'MAT_PREMIUM_TRUFFLE', 'RM_FLOUR_T55', 0.260, 'KG', '2020-01-01'),
    ('BOM_101', 'MAT_PREMIUM_TRUFFLE', 'RM_BUTTER_82', 0.200, 'KG', '2020-01-01'),
    ('BOM_102', 'MAT_PREMIUM_TRUFFLE', 'RM_COCOA_DARK', 0.150, 'KG', '2020-01-01'),
    ('BOM_103', 'MAT_PREMIUM_TRUFFLE', 'RM_SUGAR_POWDER', 0.080, 'KG', '2020-01-01');

-- ============================================================================
-- SECTION 4: MACHINES (ECC1 - 15 machines across Southern Europe plants)
-- ============================================================================
TRUNCATE TABLE MACHINE;

INSERT INTO MACHINE (MACHINE_ID, DESCRIPTION, MACHINE_TYPE, VERSION, PLANT, PRODUCTION_LINE, INSTALL_DATE, LAST_MAINTENANCE, MAX_CAPACITY_UNITS_HR, STATUS) VALUES
    ('OVEN_FR01_V1', 'Tunnel Oven Alpha', 'OVEN', 'V1.0', 'FR01', 'LINE_A', '2018-03-15', '2022-06-20', 800, 'RETIRED'),
    ('OVEN_FR01_V2', 'Tunnel Oven Alpha', 'OVEN', 'V2.0', 'FR01', 'LINE_A', '2022-07-01', '2024-11-15', 1200, 'ACTIVE'),
    ('OVEN_FR01_V3', 'Tunnel Oven Alpha+', 'OVEN', 'V3.0', 'FR01', 'LINE_B', '2024-12-01', '2025-06-01', 1500, 'ACTIVE'),
    ('MIX_FR01_V1', 'Industrial Mixer FR', 'MIXER', 'V1.0', 'FR01', 'LINE_A', '2018-03-15', '2023-03-10', 500, 'ACTIVE'),
    ('MIX_FR01_V2', 'Industrial Mixer FR+', 'MIXER', 'V2.0', 'FR01', 'LINE_B', '2023-04-01', '2025-04-01', 750, 'ACTIVE'),
    ('OVEN_BE01_V1', 'Baking Oven Bruxelles', 'OVEN', 'V1.0', 'BE01', 'LINE_A', '2019-06-10', '2023-09-15', 700, 'RETIRED'),
    ('OVEN_BE01_V2', 'Baking Oven Bruxelles', 'OVEN', 'V2.0', 'BE01', 'LINE_A', '2023-10-01', '2025-08-20', 1100, 'ACTIVE'),
    ('MIX_BE01_V1', 'High-Speed Mixer BE', 'MIXER', 'V1.0', 'BE01', 'LINE_A', '2019-06-10', '2025-01-10', 600, 'ACTIVE'),
    ('OVEN_IT01_V1', 'Forno Industriale', 'OVEN', 'V1.0', 'IT01', 'LINE_A', '2020-01-20', '2024-02-28', 900, 'ACTIVE'),
    ('OVEN_IT01_V2', 'Forno Industriale Plus', 'OVEN', 'V2.0', 'IT01', 'LINE_B', '2024-03-15', '2025-09-10', 1300, 'ACTIVE'),
    ('OVEN_ES01_V1', 'Horno de Produccion', 'OVEN', 'V1.0', 'ES01', 'LINE_A', '2020-06-15', '2024-07-20', 850, 'ACTIVE'),
    ('MIX_ES01_V1', 'Mezclador Industrial', 'MIXER', 'V1.0', 'ES01', 'LINE_A', '2020-06-15', '2025-05-10', 550, 'ACTIVE'),
    ('OVEN_PT01_V1', 'Forno Lisboa', 'OVEN', 'V1.0', 'PT01', 'LINE_A', '2021-02-01', '2024-12-15', 600, 'ACTIVE'),
    ('OVEN_DE01_V1', 'Backofen Berlin', 'OVEN', 'V1.0', 'DE01', 'LINE_A', '2021-08-10', '2025-02-28', 950, 'ACTIVE'),
    ('PACK_FR01_V1', 'Packaging Line FR', 'PACKAGING', 'V1.0', 'FR01', 'LINE_A', '2018-03-15', '2025-03-01', 2000, 'ACTIVE');

-- ============================================================================
-- SECTION 5: PURCHASE ORDERS (ECC1 - ~500 PO lines over 3 years with lot numbers)
-- ============================================================================
TRUNCATE TABLE PURCHASE_ORDER;

INSERT INTO PURCHASE_ORDER (EBELN, EBELP, LIFNR, MATNR, ORDER_DATE, DELIVERY_DATE, QTY, UNIT_PRICE_EUR, NET_AMOUNT_EUR, LOT_NUMBER, COUNTRY, PLANT, PO_STATUS)
WITH date_range AS (
    SELECT DATEADD(day, SEQ4() * 7, '2022-01-03'::DATE) AS order_date
    FROM TABLE(GENERATOR(ROWCOUNT => 157))
),
supplier_material AS (
    SELECT column1 AS LIFNR, column2 AS MATNR, column3 AS base_price, column4 AS base_qty FROM VALUES
        ('SUP_FR_FLOUR01', 'RM_FLOUR_T55', 0.65, 5000),
        ('SUP_FR_FLOUR01', 'RM_FLOUR_T65', 0.72, 3000),
        ('SUP_FR_FLOUR01', 'RM_FLOUR_WG', 0.95, 2000),
        ('SUP_FR_FLOUR01', 'RM_FLOUR_OAT', 1.10, 1500),
        ('SUP_FR_SUGAR01', 'RM_SUGAR_WHITE', 0.85, 4000),
        ('SUP_FR_SUGAR01', 'RM_SUGAR_BROWN', 1.20, 2000),
        ('SUP_FR_SUGAR01', 'RM_SUGAR_POWDER', 1.05, 1500),
        ('SUP_BE_BUTTER01', 'RM_BUTTER_82', 4.50, 2000),
        ('SUP_BE_BUTTER01', 'RM_BUTTER_VEGAN', 3.80, 800),
        ('SUP_IT_COCOA01', 'RM_COCOA_POWDER', 3.20, 1000),
        ('SUP_CH_CHOC01', 'RM_COCOA_DARK', 8.50, 800),
        ('SUP_CH_CHOC01', 'RM_COCOA_MILK', 7.20, 600),
        ('SUP_DE_FLAVOR01', 'RM_VANILLA_EXT', 45.00, 50),
        ('SUP_DE_FLAVOR01', 'RM_LEMON_OIL', 22.00, 30),
        ('SUP_ES_NUTS01', 'RM_ALMOND_WHOLE', 9.80, 500),
        ('SUP_ES_NUTS01', 'RM_HAZELNUT', 8.50, 400),
        ('SUP_PT_SALT01', 'RM_SALT_SEA', 0.35, 2000),
        ('SUP_DE_FLAVOR01', 'RM_GINGER_GRD', 12.00, 100)
    AS t(c1, c2, c3, c4)
),
base_po AS (
    SELECT
        'PO_ECC1_' || TO_CHAR(d.order_date, 'YYYYMMDD') || '_' || sm.MATNR AS EBELN,
        10 AS EBELP,
        sm.LIFNR,
        sm.MATNR,
        d.order_date,
        DATEADD(day, UNIFORM(5, 21, RANDOM()), d.order_date) AS delivery_date,
        ROUND(sm.base_qty * UNIFORM(0.6, 1.4, RANDOM()), 0) AS QTY,
        ROUND(sm.base_price * UNIFORM(0.9, 1.15, RANDOM()), 4) AS UNIT_PRICE_EUR,
        'LOT_' || REPLACE(sm.MATNR, 'RM_', '') || '_' || TO_CHAR(d.order_date, 'YYYYMMDD') AS LOT_NUMBER,
        CASE
            WHEN sm.LIFNR LIKE '%FR%' THEN 'FR'
            WHEN sm.LIFNR LIKE '%BE%' THEN 'BE'
            WHEN sm.LIFNR LIKE '%IT%' THEN 'IT'
            WHEN sm.LIFNR LIKE '%DE%' THEN 'DE'
            WHEN sm.LIFNR LIKE '%ES%' THEN 'ES'
            WHEN sm.LIFNR LIKE '%PT%' THEN 'PT'
            WHEN sm.LIFNR LIKE '%CH%' THEN 'CH'
            ELSE 'FR'
        END AS COUNTRY,
        'FR01' AS PLANT
    FROM date_range d
    CROSS JOIN supplier_material sm
    WHERE MOD(HASH(sm.MATNR || TO_CHAR(d.order_date, 'YYYYMMDD')), 4) = 0
)
SELECT EBELN, EBELP, LIFNR, MATNR, order_date, delivery_date, QTY, UNIT_PRICE_EUR,
       ROUND(QTY * UNIT_PRICE_EUR, 2) AS NET_AMOUNT_EUR, LOT_NUMBER, COUNTRY, PLANT, 'DELIVERED'
FROM base_po;

-- ============================================================================
-- SECTION 6: WORK ORDERS (ECC1 - production with lot linkage)
-- ============================================================================
TRUNCATE TABLE WORK_ORDER;
TRUNCATE TABLE WORK_ORDER_COMPONENT;

INSERT INTO WORK_ORDER (AUFNR, FINISHED_MATERIAL, MACHINE_ID, BATCH_ID, PLANT, START_DATE, END_DATE, PLANNED_QTY, ACTUAL_QTY, OUTPUT_LOT, WO_STATUS)
WITH date_range AS (
    SELECT DATEADD(day, SEQ4() * 3, '2022-01-10'::DATE) AS prod_date
    FROM TABLE(GENERATOR(ROWCOUNT => 365))
),
products AS (
    SELECT column1 AS mat_id, column2 AS machine_id, column3 AS batch_size FROM VALUES
        ('MAT_BIS_CLASSIC', 'OVEN_FR01_V2', 5000),
        ('MAT_BIS_CHOC', 'OVEN_FR01_V2', 4500),
        ('MAT_BIS_VAN', 'OVEN_FR01_V3', 4800),
        ('MAT_BIS_GRAIN', 'OVEN_BE01_V2', 3500),
        ('MAT_WAF_HAZEL', 'OVEN_IT01_V1', 3000),
        ('MAT_COOKIE_ALM', 'OVEN_ES01_V1', 2800),
        ('MAT_COOKIE_LEM', 'OVEN_ES01_V1', 2600),
        ('MAT_CRACK_SEA', 'OVEN_PT01_V1', 4000),
        ('MAT_SEASONAL', 'OVEN_DE01_V1', 3200),
        ('MAT_VEGAN_CHOC', 'OVEN_FR01_V3', 2200),
        ('MAT_PREMIUM_TRUFFLE', 'OVEN_FR01_V2', 1500)
    AS t(c1, c2, c3)
),
base_wo AS (
    SELECT
        'WO_' || p.mat_id || '_' || TO_CHAR(d.prod_date, 'YYYYMMDD') AS AUFNR,
        p.mat_id,
        CASE
            WHEN d.prod_date < '2022-07-01' AND p.machine_id = 'OVEN_FR01_V2' THEN 'OVEN_FR01_V1'
            WHEN d.prod_date < '2023-10-01' AND p.machine_id = 'OVEN_BE01_V2' THEN 'OVEN_BE01_V1'
            WHEN d.prod_date < '2024-03-15' AND p.machine_id = 'OVEN_IT01_V2' THEN 'OVEN_IT01_V1'
            WHEN d.prod_date < '2024-12-01' AND p.machine_id = 'OVEN_FR01_V3' THEN 'OVEN_FR01_V2'
            ELSE p.machine_id
        END AS machine_id,
        'BATCH_' || REPLACE(p.mat_id, 'MAT_', '') || '_' || TO_CHAR(d.prod_date, 'YYYYMMDD') AS batch_id,
        SUBSTRING(p.machine_id, 6, 4) AS plant,
        d.prod_date::TIMESTAMP_NTZ AS start_date,
        DATEADD(hour, UNIFORM(6, 12, RANDOM()), d.prod_date::TIMESTAMP_NTZ) AS end_date,
        p.batch_size AS planned_qty,
        ROUND(p.batch_size * UNIFORM(0.92, 1.02, RANDOM()), 0) AS actual_qty,
        'FG_LOT_' || REPLACE(p.mat_id, 'MAT_', '') || '_' || TO_CHAR(d.prod_date, 'YYYYMMDD') AS output_lot
    FROM date_range d
    CROSS JOIN products p
    WHERE MOD(HASH(p.mat_id || TO_CHAR(d.prod_date, 'YYYYMMDD')), 5) = 0
)
SELECT AUFNR, mat_id, machine_id, batch_id, plant, start_date, end_date, planned_qty, actual_qty, output_lot, 'COMPLETED'
FROM base_wo;

-- Insert work order components linking to PO lots
INSERT INTO WORK_ORDER_COMPONENT (AUFNR, COMPONENT_LINE, RAW_MATERIAL_ID, INPUT_LOT, PLANNED_QTY, ACTUAL_QTY, UOM)
WITH wo_bom AS (
    SELECT
        wo.AUFNR,
        b.COMPONENT_MATERIAL,
        b.QTY_PER_UNIT,
        b.UOM,
        wo.PLANNED_QTY,
        wo.ACTUAL_QTY,
        wo.START_DATE,
        ROW_NUMBER() OVER (PARTITION BY wo.AUFNR ORDER BY b.STLNR) AS comp_line
    FROM WORK_ORDER wo
    JOIN BOM b ON wo.FINISHED_MATERIAL = b.PARENT_MATERIAL
)
SELECT
    wb.AUFNR,
    wb.comp_line * 10,
    wb.COMPONENT_MATERIAL,
    (SELECT po.LOT_NUMBER
     FROM PURCHASE_ORDER po
     WHERE po.MATNR = wb.COMPONENT_MATERIAL
       AND po.DELIVERY_DATE <= wb.START_DATE::DATE
     ORDER BY po.DELIVERY_DATE DESC
     LIMIT 1),
    ROUND(wb.PLANNED_QTY * wb.QTY_PER_UNIT, 3),
    ROUND(wb.ACTUAL_QTY * wb.QTY_PER_UNIT * UNIFORM(0.98, 1.02, RANDOM()), 3),
    wb.UOM
FROM wo_bom wb;

-- ============================================================================
-- SECTION 7: ECC2 Suppliers & Machines (Northern Europe, lighter dataset)
-- ============================================================================
USE SCHEMA RAW_ECC2;
TRUNCATE TABLE LIEFERANT;

INSERT INTO LIEFERANT (LIFNR, NAME1, ORT, LAND, LIEF_GRUPPE, WARENGRUPPE, STATUS, ERDAT) VALUES
    ('LF_UK_FLOUR01', 'British Flour Mills', 'Leeds', 'UK', 'STRATEGISCH', 'MEHL', 'A', '2019-01-10'),
    ('LF_NL_DAIRY01', 'FrieslandCampina', 'Amersfoort', 'NL', 'STRATEGISCH', 'MOLKEREI', 'A', '2019-03-15'),
    ('LF_SE_SUGAR01', 'Nordic Sugar AB', 'Malmö', 'SE', 'BEVORZUGT', 'ZUCKER', 'A', '2019-06-20'),
    ('LF_DK_BUTTER01', 'Arla Foods', 'Viby', 'DK', 'STRATEGISCH', 'MOLKEREI', 'A', '2019-09-10'),
    ('LF_PL_COCOA01', 'Wawel Cocoa', 'Krakow', 'PL', 'GENEHMIGT', 'KAKAO', 'A', '2020-02-15'),
    ('LF_DE_SPICE01', 'Fuchs Gewürze', 'Dissen', 'DE', 'BEVORZUGT', 'GEWUERZE', 'A', '2020-05-20'),
    ('LF_IE_OAT01', 'Flahavans Oats', 'Kilmacthomas', 'IE', 'GENEHMIGT', 'MEHL', 'A', '2021-01-10');

TRUNCATE TABLE ROHMATERIAL;

INSERT INTO ROHMATERIAL (MATNR, MAKTX, MTART, MEINS, WARENGRUPPE, HALTBARKEIT_TAGE, LAGER_TEMP) VALUES
    ('ROH_MEHL_T55', 'Weizenmehl Typ 550', 'ROH', 'KG', 'MEHL', 365, 'RAUMTEMP'),
    ('ROH_MEHL_HAFER', 'Hafermehl', 'ROH', 'KG', 'MEHL', 240, 'RAUMTEMP'),
    ('ROH_ZUCKER_W', 'Weisszucker', 'ROH', 'KG', 'ZUCKER', 730, 'RAUMTEMP'),
    ('ROH_BUTTER_82', 'Markenbutter 82%', 'ROH', 'KG', 'MOLKEREI', 90, 'KUEHL_2_8C'),
    ('ROH_KAKAO_P', 'Kakaopulver', 'ROH', 'KG', 'KAKAO', 730, 'RAUMTEMP'),
    ('ROH_KAKAO_D70', 'Zartbitter Kuvertuere 70%', 'ROH', 'KG', 'SCHOKOLADE', 365, 'KUEHL_15_18C'),
    ('ROH_VANILLE', 'Vanilleextrakt', 'ROH', 'L', 'AROMA', 730, 'RAUMTEMP'),
    ('ROH_SALZ', 'Meersalz fein', 'ROH', 'KG', 'WUERZE', 1825, 'RAUMTEMP'),
    ('ROH_EIER_P', 'Eipulver pasteurisiert', 'ROH', 'KG', 'EIER', 365, 'RAUMTEMP'),
    ('ROH_INGWER', 'Ingwerpulver', 'ROH', 'KG', 'GEWUERZE', 730, 'RAUMTEMP');

TRUNCATE TABLE MASCHINE;

INSERT INTO MASCHINE (MASCHINE_ID, BEZEICHNUNG, MASCHINE_TYP, VERSION, WERK, FERTIGUNGSLINIE, EINBAUDATUM, LETZTE_WARTUNG, MAX_KAPAZITAET, STATUS) VALUES
    ('OFEN_UK01_V1', 'Tunnelofen London', 'OFEN', 'V1.0', 'UK01', 'LINIE_A', '2020-03-15', '2023-09-20', 800, 'STILLGELEGT'),
    ('OFEN_UK01_V2', 'Tunnelofen London+', 'OFEN', 'V2.0', 'UK01', 'LINIE_A', '2023-10-01', '2025-07-15', 1150, 'AKTIV'),
    ('OFEN_NL01_V1', 'Bakoven Amsterdam', 'OFEN', 'V1.0', 'NL01', 'LINIE_A', '2021-05-10', '2025-03-01', 750, 'AKTIV'),
    ('MIX_UK01_V1', 'Industriemischer UK', 'MISCHER', 'V1.0', 'UK01', 'LINIE_A', '2020-03-15', '2025-01-20', 500, 'AKTIV'),
    ('OFEN_SE01_V1', 'Ugn Stockholm', 'OFEN', 'V1.0', 'SE01', 'LINIE_A', '2022-01-12', '2025-06-01', 700, 'AKTIV'),
    ('OFEN_DK01_V1', 'Bageovn København', 'OFEN', 'V1.0', 'DK01', 'LINIE_A', '2022-05-22', '2025-04-15', 650, 'AKTIV'),
    ('OFEN_PL01_V1', 'Piec Warszawa', 'OFEN', 'V1.0', 'PL01', 'LINIE_A', '2023-05-10', '2025-08-01', 600, 'AKTIV'),
    ('OFEN_DE01_V1', 'Backofen Hamburg', 'OFEN', 'V1.0', 'DE01', 'LINIE_A', '2021-02-03', '2025-02-28', 900, 'AKTIV');

-- ============================================================================
-- SECTION 8: Verify data loads
-- ============================================================================
USE SCHEMA RAW_ECC1;
SELECT 'ECC1_SUPPLIERS' AS entity, COUNT(*) AS cnt FROM SUPPLIER
UNION ALL SELECT 'ECC1_RAW_MATERIALS', COUNT(*) FROM RAW_MATERIAL
UNION ALL SELECT 'ECC1_BOMS', COUNT(*) FROM BOM
UNION ALL SELECT 'ECC1_MACHINES', COUNT(*) FROM MACHINE
UNION ALL SELECT 'ECC1_PURCHASE_ORDERS', COUNT(*) FROM PURCHASE_ORDER
UNION ALL SELECT 'ECC1_WORK_ORDERS', COUNT(*) FROM WORK_ORDER
UNION ALL SELECT 'ECC1_WO_COMPONENTS', COUNT(*) FROM WORK_ORDER_COMPONENT;
