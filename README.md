# Alpine Iced Bakes: Enterprise Multi-ERP Harmonization

> Unify data from 4 heterogeneous ERP systems across 25+ countries and 10 currencies using Snowflake Dynamic Tables and Cortex AI — with zero orchestration.

## Demo Story

Alpine Iced Bakes is a fictional European CPG manufacturer that grew through acquisition. They now operate **4 ERP systems** (SAP ECC1, SAP ECC2, Oracle EBS, Microsoft Dynamics 365) across 3 regions with incompatible schemas, naming conventions, and currencies. Finance spends 3 weeks each quarter reconciling these systems. This demo shows how Snowflake eliminates that pain with declarative data pipelines and AI-powered matching.

*Alpine Iced Bakes is a fictional company created for this demo.*

## Use Cases

- **Multi-ERP schema harmonization**: Consolidate 4 ERPs with different column names into a single customer/product/sales model
- **Zero-orchestration pipelines**: Dynamic Tables auto-refresh a DAG from RAW → INTEGRATION → CONSUMPTION layers
- **Multi-currency normalization**: 10 currencies (EUR, GBP, USD, CAD, MXN, JPY, AUD, SGD, INR, KRW) converted to EUR in real time
- **AI-powered customer deduplication**: Cortex EMBED_TEXT_768 + VECTOR_COSINE_SIMILARITY matches customers across ERPs and languages
- **Auto-classification**: Cortex AI_CLASSIFY fills missing customer segments
- **Cross-language matching**: Cortex AI_TRANSLATE normalizes Japanese/Korean/German names to English
- **Anomaly detection**: Snowflake ML flags unusual sales patterns by country
- **Natural language analytics**: Semantic View + Cortex Agent for conversational BI
- **Row-level security**: Regional business units see only their own data

## Snowflake Features

| Feature | How It's Used |
|---|---|
| Dynamic Tables | Auto-refreshing DAG: RAW → INTEGRATION → CONSUMPTION |
| Cortex AI Functions | AI_CLASSIFY, AI_TRANSLATE, EMBED_TEXT_768, VECTOR_COSINE_SIMILARITY |
| Snowflake ML | Anomaly Detection on daily sales by country |
| Cortex Search | Fuzzy customer matching service |
| Semantic Views | Natural language SQL generation via Cortex Analyst |
| Cortex Agents | Conversational analytics combining semantic view + search |
| Row Access Policies | Regional data governance (North/South/Global roles) |
| Data Sharing | Cross-account data sharing setup |
| Snowflake Notebooks | Interactive demo walkthrough |
| Streamlit | Executive harmonization dashboard |

## Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                        RAW LAYER (4 ERPs)                          │
│  ┌──────────┐ ┌──────────┐ ┌──────────────┐ ┌──────────────────┐  │
│  │ SAP ECC1 │ │ SAP ECC2 │ │ Oracle EBS   │ │ MS Dynamics 365  │  │
│  │ S.Europe │ │ N.Europe │ │ N.America    │ │ Asia-Pacific     │  │
│  │ EUR      │ │ EUR, GBP │ │ USD,CAD,MXN  │ │ JPY,AUD,SGD,...  │  │
│  └────┬─────┘ └────┬─────┘ └──────┬───────┘ └────────┬─────────┘  │
│       │             │              │                   │            │
├───────┴─────────────┴──────────────┴───────────────────┴────────────┤
│                   INTEGRATION LAYER (Dynamic Tables)                │
│  ┌──────────────┐ ┌──────────────┐ ┌──────────────────────────┐    │
│  │ DIM_CUSTOMER │ │ DIM_MATERIAL │ │ FACT_SALES (+ FX → EUR)  │    │
│  └──────┬───────┘ └──────┬───────┘ └────────────┬─────────────┘    │
│         │                │                       │                  │
│  ┌──────┴────────────────┴───────────────────────┴──────────┐      │
│  │ Cortex AI: Embed, Match, Classify, Translate, Anomaly    │      │
│  └──────────────────────────────────────────────────────────┘      │
├─────────────────────────────────────────────────────────────────────┤
│                   CONSUMPTION LAYER (Dynamic Tables)                │
│  ┌──────────────────┐ ┌───────────────────────┐ ┌───────────────┐  │
│  │ DT_SALES_OVERVIEW│ │DT_SALES_BY_COUNTRY    │ │DT_SALES_PROMO │  │
│  └────────┬─────────┘ └───────────┬───────────┘ └──────┬────────┘  │
│           │                       │                     │           │
├───────────┴───────────────────────┴─────────────────────┴───────────┤
│                        ANALYTICS LAYER                              │
│  ┌──────────────┐ ┌──────────────┐ ┌──────────┐ ┌───────────────┐  │
│  │Semantic View │ │Cortex Search │ │Streamlit │ │  Notebook      │  │
│  │+ Agent       │ │(fuzzy match) │ │Dashboard │ │  (walkthrough) │  │
│  └──────────────┘ └──────────────┘ └──────────┘ └───────────────┘  │
└─────────────────────────────────────────────────────────────────────┘
```

## Quick Start

1. Clone this repo
2. Run SQL scripts 01 through 10 in a Snowflake worksheet (see [DEPLOYMENT.md](DEPLOYMENT.md))
3. Open the notebook in Snowsight for an interactive walkthrough

See [DEPLOYMENT.md](DEPLOYMENT.md) for full instructions, prerequisites, and estimated credits.

## Repository Structure

```
erp-harmonization-demo/
├── README.md                          # This file
├── DEPLOYMENT.md                      # Full deployment guide
├── agent.md                           # Agent context for Cortex Code
├── snowflake_sql/
│   ├── 01_environment_setup.sql       # Database, schemas, tables, Dynamic Tables
│   ├── 01b_additional_erp_setup.sql   # Oracle EBS + D365 schemas
│   ├── 01c_four_erp_integration.sql   # 4-ERP Dynamic Tables
│   ├── 02_sample_data.sql             # SAP ECC1/ECC2 sample data
│   ├── 02b_generate_timeseries_sales.sql # Time-series sales (Python SP)
│   ├── 02c_additional_erp_data.sql    # Oracle EBS + D365 sample data
│   ├── 03_data_sharing_setup.sql      # Cross-account data sharing
│   ├── 04_semantic_view.sql           # Semantic view for Cortex Analyst
│   ├── 05_cortex_search_customer_matching.sql # Cortex Search service
│   ├── 06_agent_setup.sql             # Cortex Agent configuration
│   ├── 07_production_quality_setup.sql # Production quality metrics
│   ├── 09_row_level_security_setup.sql # Regional RLS
│   ├── 10_cortex_ml_features.sql      # Cortex AI + ML features
│   └── demo_queries.sql               # Example queries
├── notebooks/
│   └── alpine_iced_harmonization_demo.ipynb  # Interactive Snowsight notebook
├── streamlit/
│   └── harmonisation_dashboard.py     # Executive dashboard
├── semantic_models/
│   └── alpine_iced_sales_analytics.yaml  # YAML semantic model
├── docs/
│   ├── architecture.md                # Architecture overview
│   ├── demo_guide.md                  # Step-by-step demo walkthrough
│   └── cortex_analyst_guide.md        # 50+ example NL queries
├── data/
│   └── production_quality_*.csv       # Production quality seed data
└── img/
    ├── alpine_banner.png              # Banner image
    └── alpine_logo.png                # Logo
```

## Credits

Built by Edd Dulk — Snowflake SE Team

## License

Internal Use Only — Snowflake
