# Using Cortex Analyst with Alpine Iced Bakes Semantic View

## Overview

This guide explains how to use Snowflake Cortex Analyst with the Alpine Iced Bakes semantic view for natural language data queries.

## Prerequisites

1. **Semantic View Created**: Run `snowflake_sql/04_semantic_view.sql` to create `CONSUMPTION.SV_SALES_ANALYTICS`
2. **Cortex Analyst Access**: Your Snowflake account must have Cortex Analyst enabled
3. **Proper Grants**: Your role needs SELECT privilege on the semantic view

## What is a Semantic View?

A **semantic view** is a Snowflake object that defines:
- **Tables**: Which tables/views contain the data
- **Relationships**: How tables are joined (foreign keys)
- **Dimensions**: Attributes you can filter and group by (country, product, date)
- **Metrics**: Calculations you can aggregate (revenue, count, average)

Cortex Analyst uses this metadata to understand your data and translate natural language questions into SQL queries.

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│  User asks: "What was revenue in France last quarter?"      │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│  Cortex Analyst (LLM)                                        │
│  - Reads semantic view definition                            │
│  - Understands: "revenue" = SUM(AMOUNT_EUR)                 │
│  - Understands: "France" = WHERE COUNTRY = 'FR'             │
│  - Understands: "last quarter" = QUARTER(ORDER_DATE)        │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│  Generated SQL:                                              │
│  SELECT SUM(sales.AMOUNT_EUR) AS "Total Revenue"            │
│  FROM INTEGRATION.FACT_SALES sales                           │
│  WHERE sales.COUNTRY = 'FR'                                  │
│    AND QUARTER(sales.ORDER_DATE) = QUARTER(DATEADD(...)     │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│  Snowflake executes query and returns results                │
└─────────────────────────────────────────────────────────────┘
```

## Using Cortex Analyst in Snowsight

### Step 1: Navigate to Cortex Analyst

1. Log into Snowsight
2. Click **"AI & ML"** in the left sidebar
3. Select **"Cortex Analyst"**
4. Click **"+ New Analysis"**

### Step 2: Select Semantic View

1. Choose database: `ALPINE_ICED`
2. Choose schema: `CONSUMPTION`
3. Select semantic view: `SV_SALES_ANALYTICS`
4. Click **"Start Analysis"**

### Step 3: Ask Questions in Natural Language

Start with simple questions and progressively get more complex:

#### Basic Questions

**Q: "What was the total revenue in 2024?"**
```
Expected Answer: €X,XXX,XXX
Generated SQL: SELECT SUM(sales.AMOUNT_EUR) FROM ... WHERE YEAR(ORDER_DATE) = 2024
```

**Q: "How many orders did we have?"**
```
Expected Answer: 42,880 orders
Generated SQL: SELECT COUNT(*) FROM INTEGRATION.FACT_SALES
```

#### Dimensional Queries

**Q: "Show me revenue by country"**
```
Expected Answer:
| Country | Total Revenue |
|---------|---------------|
| DE      | €X,XXX,XXX   |
| FR      | €X,XXX,XXX   |
| UK      | €X,XXX,XXX   |
...
```

**Q: "What is the revenue breakdown by customer segment?"**
```
Expected Answer:
| Customer Segment | Total Revenue |
|------------------|---------------|
| RETAIL           | €X,XXX,XXX   |
| WHOLESALE        | €X,XXX,XXX   |
| HORECA           | €X,XXX,XXX   |
...
```

#### Time-Based Queries

**Q: "Show me monthly revenue trend for 2024"**
```
Expected Answer: Line chart with months on X-axis, revenue on Y-axis
```

**Q: "Compare Q4 2023 to Q4 2024"**
```
Expected Answer:
| Year | Quarter | Total Revenue | Growth % |
|------|---------|---------------|----------|
| 2023 | 4       | €X,XXX,XXX   | -        |
| 2024 | 4       | €X,XXX,XXX   | +X%      |
```

**Q: "What day of the week has the highest average sales?"**
```
Expected Answer:
| Day of Week | Average Revenue |
|-------------|-----------------|
| Saturday    | €X,XXX         |
| Friday      | €X,XXX         |
...
```

#### Product Analysis

**Q: "Which product group generated the most revenue?"**
```
Expected Answer:
| Product Group | Total Revenue |
|---------------|---------------|
| Biscuits      | €X,XXX,XXX   |
| Cookies       | €X,XXX,XXX   |
...
```

**Q: "Show me the top 5 products by quantity sold"**
```
Expected Answer:
| Product Description              | Total Quantity |
|----------------------------------|----------------|
| Chocolate Chip Cookies Premium   | X,XXX         |
| Vanilla Wafers Classic           | X,XXX         |
...
```

#### Customer Analysis

**Q: "Who are my top 10 customers by revenue?"**
```
Expected Answer:
| Customer Name            | Total Revenue | Order Count |
|--------------------------|---------------|-------------|
| Patisserie Lumiere       | €XXX,XXX     | XX          |
| Berlin Bakery Supplies   | €XXX,XXX     | XX          |
...
```

**Q: "How many customers appear in both ERP systems?"**
```
Expected Answer: XX customers
Explanation: Shows harmonization effectiveness
```

**Q: "What percentage of revenue comes from the HORECA segment?"**
```
Expected Answer: XX% (€X,XXX,XXX out of €X,XXX,XXX total)
```

#### Cross-Dimensional Analysis

**Q: "Show me revenue by country and product group for Germany"**
```
Expected Answer:
| Country | Product Group | Total Revenue |
|---------|---------------|---------------|
| DE      | Biscuits      | €XXX,XXX     |
| DE      | Cookies       | €XXX,XXX     |
| DE      | Wafers        | €XXX,XXX     |
```

**Q: "Compare ECC1 and ECC2 system revenue"**
```
Expected Answer:
| Source System | Total Revenue | Order Count |
|---------------|---------------|-------------|
| ECC1          | €X,XXX,XXX   | XX,XXX      |
| ECC2          | €X,XXX,XXX   | XX,XXX      |
```

**Q: "What is the average order value by customer segment and country?"**
```
Expected Answer: Heatmap or table with segments × countries
```

#### Advanced Analytical Questions

**Q: "Is revenue growing or declining by country?"**
```
Expected Answer: Trend analysis showing growth rates
```

**Q: "Which products have the highest average price per unit?"**
```
Expected Answer:
| Product Description | Avg Price Per Unit |
|---------------------|-------------------|
| Premium Product A   | €XX.XX            |
| Premium Product B   | €XX.XX            |
```

**Q: "Show me seasonality patterns - which months are strongest?"**
```
Expected Answer:
| Month Name | Avg Revenue | Pattern      |
|------------|-------------|--------------|
| December   | €XXX,XXX   | Peak         |
| July       | €XXX,XXX   | Low          |
```

## Using Cortex Analyst via Python (Snowpark)

You can also query via Python for programmatic access:

```python
from snowflake.snowpark import Session
from snowflake.cortex import Analyst

# Create session
session = Session.builder.configs(connection_parameters).create()

# Initialize Cortex Analyst
analyst = Analyst(
    semantic_view="ALPINE_ICED.CONSUMPTION.SV_SALES_ANALYTICS",
    session=session
)

# Ask a question
result = analyst.ask("What was the total revenue in 2024 by country?")

# Get the answer
print(result.answer)  # Natural language answer
print(result.sql)     # Generated SQL
print(result.data)    # Pandas DataFrame with results

# Visualize
import plotly.express as px
fig = px.bar(result.data, x='Country', y='Total Revenue', 
             title='2024 Revenue by Country')
fig.show()
```

## Using Cortex Analyst in Streamlit

Integrate Cortex Analyst into a Streamlit app:

```python
import streamlit as st
from snowflake.snowpark.context import get_active_session
from snowflake.cortex import Analyst

st.title("Alpine Iced Bakes - Ask Your Data")

# Get session
session = get_active_session()

# Initialize Analyst
analyst = Analyst(
    semantic_view="ALPINE_ICED.CONSUMPTION.SV_SALES_ANALYTICS",
    session=session
)

# User input
question = st.text_input("Ask a question about your sales data:")

if question:
    with st.spinner("Analyzing..."):
        result = analyst.ask(question)
    
    st.success("✅ Answer:")
    st.write(result.answer)
    
    with st.expander("📊 View Data"):
        st.dataframe(result.data)
    
    with st.expander("🔍 View Generated SQL"):
        st.code(result.sql, language="sql")
```

## Tips for Better Results

### 1. Be Specific with Time Periods
- ✅ "Show me revenue for Q4 2024"
- ✅ "What was revenue in December 2024?"
- ❌ "Show me recent revenue" (ambiguous)

### 2. Use Domain-Specific Terms
- ✅ "HORECA segment" (defined in semantic view)
- ✅ "Product group" (defined dimension)
- ❌ "Hotel customers" (might not map correctly)

### 3. Start Simple, Then Drill Down
1. First: "What was total revenue?"
2. Then: "Show me that by country"
3. Then: "Now add customer segment breakdown"

### 4. Leverage Sample Values
The semantic view includes sample values that help the AI:
- Countries: `['FR', 'DE', 'UK', ...]` not `['France', 'Germany', ...]`
- Segments: `['RETAIL', 'WHOLESALE', 'HORECA']` exactly as defined

### 5. Ask for Comparisons
- "Compare 2023 to 2024"
- "Show me growth rate by country"
- "Which is higher: France or Germany?"

### 6. Request Visualizations
- "Show me a chart of monthly revenue"
- "Create a bar chart of top customers"
- "Visualize the trend over time"

## Common Issues & Solutions

### Issue: "I don't see my semantic view in Cortex Analyst"

**Solution:**
1. Verify it was created: `SHOW SEMANTIC VIEWS IN SCHEMA CONSUMPTION;`
2. Check grants: `GRANT SELECT ON SEMANTIC VIEW CONSUMPTION.SV_SALES_ANALYTICS TO ROLE <your_role>;`
3. Refresh Snowsight (Ctrl+Shift+R or Cmd+Shift+R)

### Issue: "Cortex Analyst returns wrong results"

**Solution:**
1. Check the generated SQL in the response
2. Verify dimension/metric descriptions are clear
3. Add sample values to guide the AI
4. Use the exact terms from the semantic view definitions

### Issue: "Query times out or is slow"

**Solution:**
1. Ensure Dynamic Tables are refreshed: `SHOW DYNAMIC TABLES;`
2. Use more specific filters (date ranges, countries)
3. Check warehouse size (might need to scale up temporarily)

### Issue: "Can't compare data across systems"

**Solution:**
Use the "Source System" dimension:
```
"Compare revenue between ECC1 and ECC2"
"Show me which customers are in both systems"
"What percentage of revenue comes from each ERP?"
```

## Advanced: Creating Custom Metrics

If you need a new metric not in the semantic view, you have two options:

### Option 1: Add to Semantic View (Recommended)
```sql
-- Edit 04_semantic_view.sql and add:
METRICS(
    ...,
    SUM(sales.AMOUNT_EUR) / NULLIF(COUNT(DISTINCT sales.CUSTOMER_KEY), 0) 
        AS "Revenue Per Customer"
        WITH DESCRIPTION 'Average revenue per unique customer'
)
```

### Option 2: Use Calculated Metrics in Query
Ask Cortex Analyst to calculate on the fly:
```
"What is the average revenue per customer by country?"
```
The AI will generate: `SUM(revenue) / COUNT(DISTINCT customer_key)`

## Integration with Power BI / Tableau

Once the semantic view is created, BI tools can also leverage it:

1. **Power BI**: Use the Snowflake connector and query `CONSUMPTION.SV_SALES_ANALYTICS`
2. **Tableau**: Connect to Snowflake and select the semantic view as the data source
3. **Both**: The semantic view acts as a star schema, making drag-and-drop analytics intuitive

The semantic view provides:
- Pre-joined tables (no manual joins needed)
- Pre-defined metrics (consistent calculations)
- Business-friendly names (not technical column names)

## Next Steps

1. **Run the Setup**: Execute `04_semantic_view.sql` to create the semantic view
2. **Test in Snowsight**: Try the example questions above
3. **Build a Streamlit App**: Create an interactive dashboard with Cortex Analyst
4. **Train Your Team**: Share this guide with business users
5. **Iterate**: Add new metrics and dimensions based on user feedback

## Resources

- [Snowflake Semantic Views Documentation](https://docs.snowflake.com/en/user-guide/views-semantic/overview)
- [Cortex Analyst Documentation](https://docs.snowflake.com/en/user-guide/snowflake-cortex/cortex-analyst)
- [Best Practices for Semantic Views](https://docs.snowflake.com/en/user-guide/views-semantic/best-practices-dev)
- [Cortex Analyst API Reference](https://docs.snowflake.com/en/developer-guide/snowflake-python-api/snowflake-cortex-analyst)

---

**Questions?** Open an issue in the GitHub repo or contact the data engineering team.

