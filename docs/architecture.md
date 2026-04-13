# Architecture Overview

## 4-ERP Data Flow

```
                     RAW LAYER                        INTEGRATION LAYER              CONSUMPTION LAYER
                  (Source Systems)                   (Dynamic Tables)               (Dynamic Tables)
                                                                                   
  RAW_ECC1 ──────┐                                                                
  (S. Europe)    │   ┌─────────────────┐                                           
    CUSTOMER     ├──>│  DIM_CUSTOMER   │   ┌──────────────────────────┐            
    MATERIAL     │   │  (30 min lag)   │   │  DT_SALES_OVERVIEW      │──> BI Tools
    SALES_ORDER  │   │  4 ERP match    │   │  DT_SALES_BY_COUNTRY    │    Power BI
                 │   └─────────────────┘   │  DT_SALES_WITH_PROMO    │    Tableau
  RAW_ECC2 ──────┤                         └──────────────────────────┘    Streamlit
  (N. Europe)    │   ┌─────────────────┐                                           
    CUSTOMER     ├──>│  DIM_MATERIAL   │   ┌──────────────────────────┐            
    MATERIAL     │   │  (30 min lag)   │   │  VW_CUSTOMER_MDQ        │──> Data     
    SALES_ORDER  │   └─────────────────┘   │  VW_ERP_SUMMARY         │    Quality  
                 │                         │  VW_HARMONIZATION_HEALTH │    Monitoring
  RAW_ORACLE_EBS─┤   ┌─────────────────┐   └──────────────────────────┘            
  (N. America)   │   │  FACT_SALES     │                                           
    HZ_CUST_ACCTS├──>│  (1 hr lag)     │   ┌──────────────────────────┐            
    MTL_ITEMS    │   │  + FX rates     │   │  VW_CORTEX_CROSS_ERP    │──> Cortex AI
    OE_LINES     │   └─────────────────┘   │  VW_AI_SEGMENT_SUGGEST  │    Matching 
                 │                         │  VW_TRANSLATED_CUSTOMERS │    & ML     
  RAW_D365 ──────┘   ┌─────────────────┐   │  VW_SALES_ANOMALIES    │            
  (Asia-Pacific)     │  CURRENCY_RATES │   └──────────────────────────┘            
    CustTable        │  MATCHING_RULES │                                           
    InventTable      └─────────────────┘                                           
    SalesLine                                                                      
```

## Database Schema

```
ALPINE_ICED DATABASE
│
├── RAW_ECC1 (Southern Europe - SAP ECC)
│     ├── CUSTOMER          (CUSTOMER_ID, NAME, COUNTRY, CUSTOMER_GROUP)
│     ├── MATERIAL          (MATERIAL_ID, DESCRIPTION, PLANT, BASE_UOM)
│     └── SALES_ORDER       (SO_ID, CUSTOMER_ID, MATERIAL_ID, NET_AMOUNT_EUR)
│
├── RAW_ECC2 (Northern Europe - SAP ECC)
│     ├── CUSTOMER          (KUNNR, NAME1, COUNTRY_CODE, SEGMENT)
│     ├── MATERIAL          (MATNR, MAKTX, PLANT, UOM)
│     └── SALES_ORDER       (VBELN, KUNNR, MATNR, AMOUNT_LOCAL, CURRENCY)
│
├── RAW_ORACLE_EBS (North America - Oracle E-Business Suite)
│     ├── HZ_CUST_ACCOUNTS  (ACCOUNT_NUMBER, ACCOUNT_NAME, COUNTRY, CURRENCY_CODE)
│     ├── MTL_SYSTEM_ITEMS_B(SEGMENT1, DESCRIPTION, ORGANIZATION_CODE)
│     └── OE_ORDER_LINES_ALL(LINE_ID, CUST_ACCOUNT_ID, UNIT_SELLING_PRICE)
│
├── RAW_D365 (Asia-Pacific - Microsoft Dynamics 365)
│     ├── CustTable         (AccountNum, Name, Country, Currency)
│     ├── InventTable       (ItemId, ItemName, ItemGroupId)
│     └── SalesLine         (SalesId, AccountNum, ItemId, LineAmount, CurrencyCode)
│
├── NON_SAP (External data)
│     └── PROMOTION_SPEND
│
├── INTEGRATION (Harmonized Layer - Dynamic Tables)
│     ├── DIM_CUSTOMER      (4-ERP merge, exact match on NAME+COUNTRY)
│     ├── DIM_MATERIAL      (4-ERP merge, exact match on DESCRIPTION)
│     ├── FACT_SALES        (4-ERP union, FX-normalized to EUR)
│     ├── CURRENCY_RATES    (10 currencies -> EUR)
│     ├── MATCHING_RULES    (configurable match strategies per ERP pair)
│     ├── VW_CUSTOMER_MDQ   (data quality monitoring)
│     ├── VW_CORTEX_CROSS_ERP_MATCHES  (AI vector matching)
│     ├── VW_AI_SEGMENT_SUGGESTIONS    (AI classification)
│     ├── VW_TRANSLATED_CUSTOMERS      (AI translation)
│     ├── VW_SALES_ANOMALIES           (ML anomaly detection)
│     ├── VW_HARMONIZATION_HEALTH      (executive dashboard)
│     └── VW_ERP_SUMMARY              (system overview)
│
├── CONSUMPTION (Presentation Layer - Dynamic Tables)
│     ├── DT_SALES_OVERVIEW
│     ├── DT_SALES_BY_COUNTRY_PRODUCT
│     ├── DT_SALES_WITH_PROMO
│     └── SV_SALES_ANALYTICS (Semantic View for Cortex Analyst)
│
├── AGENTS
│     └── ALPINE_AGENT (Cortex Agent: semantic view + search)
│
└── PUBLIC
      ├── ALPINE_ICED_REPO (Git integration)
      └── ALPINE_ICED_NOTEBOOK (Workspace notebook)

ALPINE_ICED_WH WAREHOUSE (X-SMALL, auto-suspend 60s)
```

## Currencies Supported

| Currency | Region | ERP Source |
|---|---|---|
| EUR | EU | ECC1, ECC2 |
| GBP | UK | ECC2 |
| USD | US | Oracle EBS |
| CAD | Canada | Oracle EBS |
| MXN | Mexico | Oracle EBS |
| JPY | Japan | D365 |
| AUD | Australia | D365 |
| SGD | Singapore | D365 |
| INR | India | D365 |
| KRW | South Korea | D365 |

