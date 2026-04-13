# Demo Talk Track: Alpine Iced Bakes ERP Harmonization

**Audience**: CIO / IT Leadership, Data Engineering, Business Analysts
**Duration**: 15-20 minutes
**Delivery**: Snowflake Notebook (interactive) or slide deck + live Snowsight

---

## Opening (2 minutes)

**Setup the problem:**

> "Alpine Iced Bakes is a CPG manufacturer that grew through acquisition. They now run 4 ERP systems — SAP ECC1 in Southern Europe, SAP ECC2 in Northern Europe, Oracle EBS in North America, and Microsoft Dynamics 365 in Asia-Pacific."

> "Each system has completely different column names. SAP calls a customer 'CUSTOMER_ID' and 'NAME'. Oracle calls it 'ACCOUNT_NUMBER' and 'ACCOUNT_NAME'. Dynamics uses 'AccountNum' and 'Name'. And they operate in 10 different currencies."

> "Finance spends **3 weeks every quarter** just reconciling these systems. Duplicate customers inflate KPIs. Currency differences prevent apples-to-apples comparisons. There's no single view of global sales."

**Show**: Raw data from each ERP (4 quick queries showing different schemas)

---

## Section 1: Dynamic Tables — Zero Orchestration (4 minutes)

**Explain the solution:**

> "With Snowflake Dynamic Tables, we define the harmonization logic once in SQL. Snowflake manages the entire pipeline — dependencies, refresh schedule, incremental processing. No Airflow, no dbt scheduler, no cron jobs."

> "Think of it as declaring 'what' you want, not 'how' to get it. The RAW layer feeds INTEGRATION, which feeds CONSUMPTION. Snowflake resolves the DAG automatically."

**Show**: 
- The harmonized DIM_CUSTOMER — same Lumiere customer, now one row with all source IDs preserved
- Harmonization stats chart — customers by source system, cross-system match rates
- Key point: "We went from 180+ raw records to ~150 true unique customers"

**Talking point for Data Engineers:**
> "Dynamic Tables create a native Snowflake DAG with automatic dependency resolution and incremental refresh. Zero external orchestrator, and Snowflake optimizes the refresh for cost."

---

## Section 2: Multi-Currency Normalization (2 minutes)

**Show**: Revenue by ERP system — all normalized to EUR

> "Sales arrive in 10 different currencies. The FACT_SALES Dynamic Table automatically joins to our currency rates table. When rates change, the Dynamic Table refreshes. Every amount is in EUR for consistent comparison."

**Show**: Revenue by country chart — 15+ countries on a single view

> "For the first time, leadership can see Japan next to France, normalized to the same currency, in the same dashboard. No manual conversion spreadsheets."

---

## Section 3: Cortex AI Customer Matching (3 minutes)

**This is the "wow moment":**

> "Exact string matching works within one ERP, but fails across systems. 'Patisserie Lumiere NYC' in Oracle is the same as 'Patisserie Lumiere' in SAP. 'Munich Pastry US Import' is the same as 'Munchner Backerei'."

> "Cortex AI's EMBED_TEXT_768 converts customer names into 768-dimensional vectors. Then VECTOR_COSINE_SIMILARITY measures how semantically close they are — regardless of language, formatting, or abbreviation."

**Show**: 
- Cross-ERP match results with similarity scores
- High/Medium confidence categories
- Bubble chart showing AI-discovered matches between system pairs

> "These matches were completely invisible to the exact-string approach. And all of this runs inside Snowflake — no data leaves your account, no external API keys."

---

## Section 4: AI Functions — Classification & Translation (2 minutes)

> "Two more common problems in multi-ERP consolidation: missing segments and language barriers."

**Show**: AI_CLASSIFY results — customers auto-categorized with confidence scores

> "Some customers arrived without a segment. Cortex AI_CLASSIFY predicts the right segment based on name, location, and purchase patterns."

**Show**: AI_TRANSLATE results — Japanese/Korean names with English translations

> "And for cross-language matching, Cortex AI_TRANSLATE normalizes non-English names so they can be compared to English equivalents."

> "Again — all built-in Cortex functions. No external services, no data movement, no API keys."

---

## Section 5: Anomaly Detection (2 minutes)

> "Once you have a unified view, you can start catching problems automatically. We trained a Snowflake ML Anomaly Detection model on daily sales by country."

**Show**: Anomaly detection results — countries with flagged anomalies

> "This catches data loading errors like wrong currency conversions, duplicate order imports, or genuine business events like unexpected promotions. It's your early warning system for data quality."

---

## Section 6: Live Pipeline Demo (3 minutes)

**This makes it tangible:**

> "Let me show you what happens when new data arrives."

1. Show current state of CONSUMPTION layer
2. Insert 5 new orders into RAW_ECC1 (live)
3. Trigger Dynamic Table refresh
4. Show new orders flowing through the entire pipeline

> "These 5 orders just went through: raw table → harmonized + currency-normalized → BI-ready consumption layer. In production, this happens automatically based on target lag. Zero intervention."

**Clean up**: Delete demo orders

---

## Section 7: Data Quality Dashboard (1 minute)

**Show**: Quality metrics — total customers, duplicates, missing segments, quality score

> "The data quality dashboard gives you a real-time health check: how many duplicates remain, how many segments are missing, and an overall quality score. This is your governance layer."

---

## Closing (1 minute)

**Summary slide or health dashboard:**

> "To summarize what we replaced: 3 weeks of quarterly reconciliation, 4 ETL pipelines, 2 middleware tools, and a manual spreadsheet process."

> "What we use now: Snowflake Dynamic Tables for zero-orchestration pipelines, and Cortex AI for intelligent matching, classification, and anomaly detection. Data flows automatically. AI fills the gaps. Anomalies surface before they hit the P&L."

---

## Q&A Preparation

### Expected Questions

**"How long does the initial setup take?"**
> About 30 minutes to run all scripts. After that, everything is automatic.

**"What happens when a new ERP is acquired?"**
> Add a new RAW schema, extend the Dynamic Table SQL with another UNION ALL, and it joins the pipeline. Usually 1-2 hours of work.

**"How much does this cost?"**
> An XSMALL warehouse for the pipeline (~$2/hour when running). Dynamic Tables only consume compute during refresh. Cortex AI is per-function-call. Total for a 1-hour demo: ~5-7 credits.

**"Can we see this with our own data?"**
> Absolutely. The architecture is generic. Replace the RAW layer with your actual ERP tables and adjust the harmonization mappings.

**"How does this compare to Informatica/Talend/dbt?"**
> Dynamic Tables are native to Snowflake — no external orchestrator, no additional licensing, no infrastructure. And Cortex AI for matching/classification is built-in, not a separate product.
