USE ROLE ALPINE_ICED_ROLE;
USE WAREHOUSE ALPINE_ICED_WH;
USE DATABASE ALPINE_ICED;

-- ============================================================================
-- Additional ERP Schemas: Oracle EBS (North America) + Microsoft D365 (APAC)
-- ============================================================================
-- Extends the Alpine Iced Bakes demo from 2 SAP systems to 4 heterogeneous ERPs.
-- Each schema uses the native naming conventions of the source ERP.
-- ============================================================================

-- ============================================================================
-- SECTION 1: Oracle E-Business Suite (North America)
-- ============================================================================
CREATE OR REPLACE SCHEMA RAW_ORACLE_EBS COMMENT = 'Oracle E-Business Suite - North America operations (US, CA, MX)';

USE SCHEMA RAW_ORACLE_EBS;

CREATE OR REPLACE TABLE HZ_CUST_ACCOUNTS (
    CUST_ACCOUNT_ID   NUMBER NOT NULL,
    ACCOUNT_NUMBER    STRING NOT NULL,
    ACCOUNT_NAME      STRING,
    CITY              STRING,
    STATE_PROVINCE    STRING,
    COUNTRY           STRING,
    CUSTOMER_CLASS    STRING,
    ACCOUNT_STATUS    STRING DEFAULT 'A',
    CURRENCY_CODE     STRING DEFAULT 'USD',
    CREATION_DATE     TIMESTAMP_NTZ,
    CONSTRAINT PK_HZ_CUST PRIMARY KEY (CUST_ACCOUNT_ID)
);

CREATE OR REPLACE TABLE MTL_SYSTEM_ITEMS_B (
    INVENTORY_ITEM_ID  NUMBER NOT NULL,
    SEGMENT1           STRING NOT NULL,
    DESCRIPTION        STRING,
    ORGANIZATION_CODE  STRING,
    PRIMARY_UOM_CODE   STRING,
    ITEM_CATALOG_GROUP STRING,
    CONSTRAINT PK_MTL_ITEMS PRIMARY KEY (INVENTORY_ITEM_ID)
);

CREATE OR REPLACE TABLE OE_ORDER_LINES_ALL (
    LINE_ID            NUMBER NOT NULL,
    HEADER_ID          NUMBER NOT NULL,
    CUST_ACCOUNT_ID    NUMBER,
    INVENTORY_ITEM_ID  NUMBER,
    ORDER_DATE         DATE,
    ORDERED_QUANTITY   NUMBER(18,3),
    UNIT_SELLING_PRICE NUMBER(18,2),
    CURRENCY_CODE      STRING DEFAULT 'USD',
    SHIP_TO_COUNTRY    STRING,
    LINE_STATUS        STRING DEFAULT 'CLOSED',
    CONSTRAINT PK_OE_LINES PRIMARY KEY (LINE_ID)
);

-- ============================================================================
-- SECTION 2: Microsoft Dynamics 365 (Asia-Pacific)
-- ============================================================================
CREATE OR REPLACE SCHEMA RAW_D365 COMMENT = 'Microsoft Dynamics 365 Finance & Operations - APAC (JP, AU, SG, IN, KR)';

USE SCHEMA RAW_D365;

CREATE OR REPLACE TABLE CustTable (
    AccountNum    STRING NOT NULL,
    Name          STRING,
    City          STRING,
    Country       STRING,
    CustGroup     STRING,
    Currency      STRING,
    Blocked       NUMBER DEFAULT 0,
    CreatedDate   DATE,
    CONSTRAINT PK_CUSTTABLE PRIMARY KEY (AccountNum)
);

CREATE OR REPLACE TABLE InventTable (
    ItemId        STRING NOT NULL,
    ItemName      STRING,
    ItemGroupId   STRING,
    UnitId        STRING,
    CONSTRAINT PK_INVENTTABLE PRIMARY KEY (ItemId)
);

CREATE OR REPLACE TABLE SalesLine (
    SalesId       STRING NOT NULL,
    LineNum       NUMBER NOT NULL,
    AccountNum    STRING,
    ItemId        STRING,
    SalesDate     DATE,
    SalesQty      NUMBER(18,3),
    LineAmount    NUMBER(18,2),
    CurrencyCode  STRING,
    DeliveryCountry STRING,
    SalesStatus   NUMBER DEFAULT 3,
    CONSTRAINT PK_SALESLINE PRIMARY KEY (SalesId, LineNum)
);

-- ============================================================================
-- SECTION 3: Supporting Tables
-- ============================================================================
USE SCHEMA INTEGRATION;

CREATE TABLE IF NOT EXISTS CURRENCY_RATES (
    FROM_CURRENCY   STRING NOT NULL,
    TO_CURRENCY     STRING NOT NULL DEFAULT 'EUR',
    RATE            FLOAT NOT NULL,
    EFFECTIVE_DATE  DATE NOT NULL,
    CONSTRAINT PK_RATES PRIMARY KEY (FROM_CURRENCY, TO_CURRENCY, EFFECTIVE_DATE)
);

TRUNCATE TABLE CURRENCY_RATES;

INSERT INTO CURRENCY_RATES (FROM_CURRENCY, TO_CURRENCY, RATE, EFFECTIVE_DATE) VALUES
    ('EUR', 'EUR', 1.0000, '2022-01-01'),
    ('GBP', 'EUR', 1.1500, '2022-01-01'),
    ('USD', 'EUR', 0.9200, '2022-01-01'),
    ('JPY', 'EUR', 0.0069, '2022-01-01'),
    ('AUD', 'EUR', 0.6300, '2022-01-01'),
    ('SGD', 'EUR', 0.6800, '2022-01-01'),
    ('INR', 'EUR', 0.0110, '2022-01-01'),
    ('KRW', 'EUR', 0.0007, '2022-01-01'),
    ('CAD', 'EUR', 0.6900, '2022-01-01'),
    ('MXN', 'EUR', 0.0530, '2022-01-01');

CREATE TABLE IF NOT EXISTS MATCHING_RULES (
    RULE_ID             NUMBER IDENTITY PRIMARY KEY,
    ENTITY_TYPE         STRING NOT NULL COMMENT 'CUSTOMER or MATERIAL',
    SOURCE_SYSTEM_A     STRING NOT NULL,
    SOURCE_SYSTEM_B     STRING NOT NULL,
    MATCH_STRATEGY      STRING NOT NULL COMMENT 'EXACT, FUZZY, CORTEX_EMBED, MANUAL',
    MATCH_FIELDS        STRING COMMENT 'JSON describing fields to compare',
    CONFIDENCE_THRESHOLD FLOAT DEFAULT 0.85,
    IS_ACTIVE           BOOLEAN DEFAULT TRUE,
    EFFECTIVE_DATE      DATE DEFAULT CURRENT_DATE(),
    NOTES               STRING,
    CREATED_BY          STRING DEFAULT CURRENT_USER(),
    CREATED_AT          TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

TRUNCATE TABLE MATCHING_RULES;

INSERT INTO MATCHING_RULES (ENTITY_TYPE, SOURCE_SYSTEM_A, SOURCE_SYSTEM_B, MATCH_STRATEGY, MATCH_FIELDS, CONFIDENCE_THRESHOLD, NOTES) VALUES
    ('CUSTOMER', 'ECC1', 'ECC2', 'EXACT', '{"fields": ["NAME+COUNTRY"]}', 1.0, 'Legacy rule: exact name+country match between SAP systems'),
    ('CUSTOMER', 'ECC1', 'ORA', 'CORTEX_EMBED', '{"fields": ["NAME+CITY+COUNTRY"], "model": "e5-base-v2"}', 0.85, 'Cross-vendor: semantic matching required due to different naming conventions'),
    ('CUSTOMER', 'ECC1', 'D365', 'CORTEX_EMBED', '{"fields": ["NAME+CITY+COUNTRY"], "model": "e5-base-v2"}', 0.85, 'Cross-vendor + cross-language: Japanese/Korean names need embedding'),
    ('CUSTOMER', 'ECC2', 'ORA', 'CORTEX_EMBED', '{"fields": ["NAME+CITY+COUNTRY"], "model": "e5-base-v2"}', 0.85, 'Cross-vendor matching'),
    ('CUSTOMER', 'ECC2', 'D365', 'CORTEX_EMBED', '{"fields": ["NAME+CITY+COUNTRY"], "model": "e5-base-v2"}', 0.85, 'Cross-vendor matching'),
    ('CUSTOMER', 'ORA', 'D365', 'FUZZY', '{"fields": ["NAME+COUNTRY"], "algorithm": "EDITDISTANCE", "max_distance": 3}', 0.80, 'Both non-SAP: fuzzy string matching sufficient'),
    ('MATERIAL', 'ECC1', 'ECC2', 'EXACT', '{"fields": ["DESCRIPTION+PLANT"]}', 1.0, 'Same vendor: exact match on description+plant'),
    ('MATERIAL', 'ECC1', 'ORA', 'CORTEX_EMBED', '{"fields": ["DESCRIPTION"], "model": "e5-base-v2"}', 0.80, 'Different naming: "Classic Butter Biscuit" vs "Butter Cookie Classic"'),
    ('MATERIAL', 'ECC1', 'D365', 'CORTEX_EMBED', '{"fields": ["DESCRIPTION"], "model": "e5-base-v2"}', 0.80, 'Different naming + potential translations'),
    ('MATERIAL', 'ORA', 'D365', 'FUZZY', '{"fields": ["DESCRIPTION"], "algorithm": "EDITDISTANCE", "max_distance": 5}', 0.75, 'Non-SAP to non-SAP matching');

-- ============================================================================
-- SETUP COMPLETE
-- ============================================================================
-- Next: Run 02c_additional_erp_data.sql to load Oracle EBS + D365 sample data
-- ============================================================================
