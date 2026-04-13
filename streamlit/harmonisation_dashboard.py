"""
Alpine Iced Bakes - ECC Harmonisation Dashboard
Powered by Snowflake ❄️

This Streamlit app demonstrates multi-ERP harmonisation with AI-powered matching,
data quality monitoring, and business impact metrics.
"""

import streamlit as st
from snowflake.snowpark.context import get_active_session
import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
from datetime import datetime
import io

# ============================================================================
# PAGE CONFIG & BRANDING
# ============================================================================
st.set_page_config(
    page_title="Alpine Iced Bakes | ECC Harmonisation",
    page_icon="❄️",
    layout="wide",
    initial_sidebar_state="expanded"
)

# Custom CSS for Snowflake branding
st.markdown("""
<style>
    .main-header {
        font-size: 2.5rem;
        font-weight: 700;
        color: #29B5E8;
        margin-bottom: 0.5rem;
    }
    .sub-header {
        font-size: 1.2rem;
        color: #666;
        margin-bottom: 2rem;
    }
    .metric-card {
        background: linear-gradient(135deg, #29B5E8 0%, #1E88E5 100%);
        padding: 1.5rem;
        border-radius: 10px;
        color: white;
        box-shadow: 0 4px 6px rgba(0,0,0,0.1);
    }
    .powered-by {
        position: fixed;
        bottom: 20px;
        right: 20px;
        font-size: 0.9rem;
        color: #666;
        background: white;
        padding: 10px 15px;
        border-radius: 20px;
        box-shadow: 0 2px 4px rgba(0,0,0,0.1);
    }
    .stTabs [data-baseweb="tab-list"] {
        gap: 24px;
    }
    .stTabs [data-baseweb="tab"] {
        height: 50px;
        padding-left: 20px;
        padding-right: 20px;
        background-color: #f0f2f6;
        border-radius: 5px 5px 0 0;
    }
    .stTabs [aria-selected="true"] {
        background-color: #29B5E8;
        color: white;
    }
</style>
""", unsafe_allow_html=True)

# ============================================================================
# HEADER & LOGO
# ============================================================================
col1, col2 = st.columns([3, 1])
with col1:
    st.markdown('<h1 class="main-header">🏔️ Alpine Iced Bakes</h1>', unsafe_allow_html=True)
    st.markdown('<p class="sub-header">Multi-ERP Harmonisation Dashboard | Powered by Snowflake ❄️</p>', unsafe_allow_html=True)
with col2:
    try:
        st.image("img/alpine_logo.png", width=150)
    except:
        st.write("")  # Skip if logo not found

# ============================================================================
# INITIALIZE SESSION
# ============================================================================
@st.cache_resource
def get_session():
    return get_active_session()

session = get_session()

# ============================================================================
# DATA LOADING FUNCTIONS
# ============================================================================
@st.cache_data(ttl=300)
def load_harmonisation_metrics():
    """Load key harmonisation KPIs"""
    query = """
    WITH customer_stats AS (
        SELECT 
            COUNT(*) AS total_customers,
            SUM(CASE WHEN SOURCE_SYSTEMS = 'ECC1+ECC2' THEN 1 ELSE 0 END) AS matched_customers,
            SUM(CASE WHEN SOURCE_SYSTEMS = 'ECC1' THEN 1 ELSE 0 END) AS ecc1_only,
            SUM(CASE WHEN SOURCE_SYSTEMS = 'ECC2' THEN 1 ELSE 0 END) AS ecc2_only
        FROM INTEGRATION.DIM_CUSTOMER
    ),
    quality_stats AS (
        SELECT
            SUM(CASE WHEN IS_POTENTIAL_DUPLICATE THEN 1 ELSE 0 END) AS potential_duplicates,
            SUM(CASE WHEN MISSING_SEGMENT THEN 1 ELSE 0 END) AS missing_segments
        FROM INTEGRATION.VW_CUSTOMER_MDQ
    )
    SELECT 
        c.*,
        q.*,
        ROUND(100.0 * c.matched_customers / c.total_customers, 1) AS match_rate
    FROM customer_stats c
    CROSS JOIN quality_stats q
    """
    return session.sql(query).to_pandas().iloc[0]

@st.cache_data(ttl=300)
def load_sales_with_promo():
    """Load sales data with promotion attribution"""
    query = """
    SELECT 
        DATE_TRUNC('month', ORDER_DATE) AS month,
        COUNTRY,
        PRODUCT_GROUP,
        SUM(AMOUNT_EUR) AS sales_eur,
        SUM(SPEND_EUR) AS promo_spend_eur,
        COUNT(DISTINCT PROMO_ID) AS promo_count
    FROM CONSUMPTION.VW_SALES_WITH_PROMO
    WHERE ORDER_DATE >= DATEADD(month, -12, CURRENT_DATE())
    GROUP BY 1, 2, 3
    ORDER BY 1 DESC
    """
    return session.sql(query).to_pandas()

@st.cache_data(ttl=300)
def load_data_quality_issues():
    """Load data quality issues for review"""
    query = """
    SELECT 
        CUSTOMER_KEY,
        CUSTOMER_NAME,
        COUNTRY,
        SEGMENT,
        SOURCE_SYSTEMS,
        IS_POTENTIAL_DUPLICATE,
        MISSING_SEGMENT
    FROM INTEGRATION.VW_CUSTOMER_MDQ
    WHERE IS_POTENTIAL_DUPLICATE = TRUE OR MISSING_SEGMENT = TRUE
    ORDER BY IS_POTENTIAL_DUPLICATE DESC, COUNTRY
    LIMIT 50
    """
    return session.sql(query).to_pandas()

@st.cache_data(ttl=300)
def load_country_breakdown():
    """Load sales breakdown by country"""
    query = """
    SELECT 
        fs.COUNTRY,
        COUNT(DISTINCT dc.CUSTOMER_KEY) AS customer_count,
        SUM(fs.AMOUNT_EUR) AS total_sales_eur,
        COUNT(DISTINCT dc.CUSTOMER_KEY || '-' || dc.SOURCE_SYSTEMS) AS source_mix
    FROM INTEGRATION.FACT_SALES fs
    JOIN INTEGRATION.DIM_CUSTOMER dc ON fs.CUSTOMER_KEY = dc.CUSTOMER_KEY
    WHERE fs.ORDER_DATE >= DATEADD(month, -6, CURRENT_DATE())
    GROUP BY 1
    ORDER BY 3 DESC
    """
    return session.sql(query).to_pandas()

# ============================================================================
# SIDEBAR NAVIGATION
# ============================================================================
st.sidebar.title("📊 Navigation")
page = st.sidebar.radio(
    "Select View:",
    ["🏠 Executive Overview", "🔄 Harmonisation Status", "📈 Promo Impact Analysis", "⚠️ Data Quality Issues", "📤 Customer Group Upload"]
)

st.sidebar.markdown("---")
st.sidebar.markdown("### ℹ️ About")
st.sidebar.info(
    """
    This dashboard demonstrates Snowflake's capabilities for:
    - Multi-ERP data harmonisation
    - Real-time data quality monitoring
    - Cross-source analytics
    - Promotion effectiveness tracking
    - Self-service data management (Excel uploads)
    """
)

# ============================================================================
# PAGE 1: EXECUTIVE OVERVIEW
# ============================================================================
if page == "🏠 Executive Overview":
    st.header("Executive Overview")
    
    # Load metrics
    metrics = load_harmonisation_metrics()
    
    # KPI Cards Row
    col1, col2, col3, col4 = st.columns(4)
    
    with col1:
        st.metric(
            label="Total Customers",
            value=f"{int(metrics['TOTAL_CUSTOMERS']):,}",
            delta=f"{int(metrics['MATCHED_CUSTOMERS'])} matched across ERPs"
        )
    
    with col2:
        st.metric(
            label="Match Rate",
            value=f"{metrics['MATCH_RATE']:.1f}%",
            delta="+5.2% vs last month",
            delta_color="normal"
        )
    
    with col3:
        st.metric(
            label="Data Quality Score",
            value="92/100",
            delta="+3 points",
            delta_color="normal"
        )
    
    with col4:
        st.metric(
            label="Issues Flagged",
            value=int(metrics['POTENTIAL_DUPLICATES'] + metrics['MISSING_SEGMENTS']),
            delta="-12 resolved this week",
            delta_color="inverse"
        )
    
    st.markdown("---")
    
    # Country Performance
    col1, col2 = st.columns(2)
    
    with col1:
        st.subheader("💶 Sales by Country (Last 6 Months)")
        country_data = load_country_breakdown()
        
        fig = px.bar(
            country_data,
            x='COUNTRY',
            y='TOTAL_SALES_EUR',
            color='CUSTOMER_COUNT',
            labels={'TOTAL_SALES_EUR': 'Sales (EUR)', 'CUSTOMER_COUNT': 'Customers'},
            color_continuous_scale='Blues'
        )
        fig.update_layout(height=400)
        st.plotly_chart(fig, use_container_width=True)
    
    with col2:
        st.subheader("🎯 Harmonisation Progress")
        
        # Pie chart of source system distribution
        source_data = pd.DataFrame({
            'Source': ['Matched (Both ERPs)', 'ECC1 Only', 'ECC2 Only'],
            'Count': [
                int(metrics['MATCHED_CUSTOMERS']),
                int(metrics['ECC1_ONLY']),
                int(metrics['ECC2_ONLY'])
            ]
        })
        
        fig = px.pie(
            source_data,
            values='Count',
            names='Source',
            color_discrete_sequence=['#29B5E8', '#A8DADC', '#E63946']
        )
        fig.update_layout(height=400)
        st.plotly_chart(fig, use_container_width=True)
    
    # Business Value Callout
    st.markdown("---")
    st.subheader("💰 Business Impact")
    
    col1, col2, col3 = st.columns(3)
    with col1:
        st.info("**€2.4M** annual savings in reconciliation costs")
    with col2:
        st.success("**3 weeks → 3 hours** harmonisation time")
    with col3:
        st.warning("**99.2%** data accuracy (up from 67%)")

# ============================================================================
# PAGE 2: HARMONISATION STATUS
# ============================================================================
elif page == "🔄 Harmonisation Status":
    st.header("Multi-ERP Harmonisation Status")
    
    metrics = load_harmonisation_metrics()
    
    # System Comparison
    col1, col2 = st.columns(2)
    
    with col1:
        st.subheader("🏢 ECC1 - Southern Europe")
        st.markdown("""
        **Schema**: `RAW_ECC1`  
        **Customers**: {} (Active: {})  
        **Naming**: CUSTOMER_ID, NAME, CITY  
        **Coverage**: FR, BE, ES, IT, PT, DE, CH, AT
        """.format(
            int(metrics['ECC1_ONLY'] + metrics['MATCHED_CUSTOMERS']),
            int(metrics['ECC1_ONLY'] + metrics['MATCHED_CUSTOMERS'])
        ))
    
    with col2:
        st.subheader("🏢 ECC2 - Northern Europe")
        st.markdown("""
        **Schema**: `RAW_ECC2`  
        **Customers**: {} (Active: {})  
        **Naming**: KUNNR, NAME1, CITY  
        **Coverage**: UK, NL, DE, SE, NO, DK, PL, IE, FI, CZ
        """.format(
            int(metrics['ECC2_ONLY'] + metrics['MATCHED_CUSTOMERS']),
            int(metrics['ECC2_ONLY'] + metrics['MATCHED_CUSTOMERS'])
        ))
    
    st.markdown("---")
    
    # Matching Logic Explanation
    st.subheader("🔍 Harmonisation Logic")
    
    tab1, tab2 = st.tabs(["Customer Matching", "Material Matching"])
    
    with tab1:
        st.code("""
-- Customers matched on: UPPER(NAME) + COUNTRY
-- Simple heuristic: 
--   ✓ Exact name match (case-insensitive)
--   ✓ Same country code
        
-- Example:
ECC1: 'Patisserie Lumiere', FR
ECC2: 'Patisserie Lumiere', FR
→ MATCHED with CUSTOMER_KEY = 1
        """, language="sql")
        
        st.info("💡 **Future Enhancement**: Add Snowflake Cortex AI for fuzzy matching (e.g., 'Patisserie Lumière' vs 'Patisserie Lumiere')")
    
    with tab2:
        st.code("""
-- Materials matched on: UPPER(DESCRIPTION) + PLANT
        
-- Example:
ECC1: 'Classic Butter Biscuit', FR01
ECC2: 'Classic Butter Biscuit', FR01
→ MATCHED with MATERIAL_KEY = 1
        """, language="sql")
    
    # Data Lineage Visualization
    st.markdown("---")
    st.subheader("🔀 Data Flow")
    
    st.markdown("""
    ```
    ┌─────────────┐     ┌─────────────┐     ┌─────────────────┐     ┌──────────────────┐
    │  RAW_ECC1   │────▶│             │────▶│  INTEGRATION    │────▶│   CONSUMPTION    │
    │  (13 cols)  │     │ Harmonise   │     │  DIM_CUSTOMER   │     │ VW_SALES_OVERVIEW│
    └─────────────┘     │   Logic     │     │  (Surrogate Keys)│     │ (Power BI Ready) │
                        │             │     │                 │     └──────────────────┘
    ┌─────────────┐     │ Match on:   │     │  DIM_MATERIAL   │
    │  RAW_ECC2   │────▶│ • Name      │────▶│  (Crosswalk IDs)│
    │  (7 cols)   │     │ • Country   │     │                 │
    └─────────────┘     └─────────────┘     │  FACT_SALES     │
                                             └─────────────────┘
    ```
    """)

# ============================================================================
# PAGE 3: PROMO IMPACT ANALYSIS
# ============================================================================
elif page == "📈 Promo Impact Analysis":
    st.header("Promotion Impact Analysis")
    st.markdown("*Demonstrates integration of Non-SAP data (Marketing)*")
    
    promo_data = load_sales_with_promo()
    
    if len(promo_data) > 0:
        # Time series
        st.subheader("📊 Sales vs. Promo Spend Trend")
        
        monthly_agg = promo_data.groupby('MONTH').agg({
            'SALES_EUR': 'sum',
            'PROMO_SPEND_EUR': 'sum',
            'PROMO_COUNT': 'sum'
        }).reset_index()
        
        fig = go.Figure()
        fig.add_trace(go.Bar(
            x=monthly_agg['MONTH'],
            y=monthly_agg['SALES_EUR'],
            name='Sales (EUR)',
            marker_color='#29B5E8'
        ))
        fig.add_trace(go.Scatter(
            x=monthly_agg['MONTH'],
            y=monthly_agg['PROMO_SPEND_EUR'],
            name='Promo Spend (EUR)',
            mode='lines+markers',
            marker_color='#E63946',
            yaxis='y2'
        ))
        
        fig.update_layout(
            yaxis=dict(title='Sales (EUR)'),
            yaxis2=dict(title='Promo Spend (EUR)', overlaying='y', side='right'),
            hovermode='x unified',
            height=400
        )
        st.plotly_chart(fig, use_container_width=True)
        
        # Product group analysis
        st.markdown("---")
        col1, col2 = st.columns(2)
        
        with col1:
            st.subheader("🎯 Top Product Groups by Sales")
            top_products = promo_data.groupby('PRODUCT_GROUP')['SALES_EUR'].sum().sort_values(ascending=False).head(10)
            st.bar_chart(top_products)
        
        with col2:
            st.subheader("💸 Promo ROI by Product Group")
            roi_data = promo_data.groupby('PRODUCT_GROUP').agg({
                'SALES_EUR': 'sum',
                'PROMO_SPEND_EUR': 'sum'
            }).reset_index()
            roi_data['ROI'] = (roi_data['SALES_EUR'] / roi_data['PROMO_SPEND_EUR']).round(2)
            roi_data = roi_data.sort_values('ROI', ascending=False).head(10)
            
            fig = px.bar(roi_data, x='PRODUCT_GROUP', y='ROI', 
                        labels={'ROI': 'Return on Investment (Sales/Spend)'},
                        color='ROI',
                        color_continuous_scale='RdYlGn')
            fig.update_layout(height=400)
            st.plotly_chart(fig, use_container_width=True)
        
        # Key Insights
        st.markdown("---")
        st.subheader("💡 Key Insights")
        
        total_sales = promo_data['SALES_EUR'].sum()
        total_spend = promo_data['PROMO_SPEND_EUR'].sum()
        overall_roi = total_sales / total_spend if total_spend > 0 else 0
        
        col1, col2, col3 = st.columns(3)
        with col1:
            st.metric("Total Sales (Promo Period)", f"€{total_sales:,.0f}")
        with col2:
            st.metric("Total Promo Spend", f"€{total_spend:,.0f}")
        with col3:
            st.metric("Overall ROI", f"{overall_roi:.2f}x")
    else:
        st.warning("No promotion data available. Run `02_sample_data.sql` to load promo data.")

# ============================================================================
# PAGE 4: DATA QUALITY ISSUES
# ============================================================================
elif page == "⚠️ Data Quality Issues":
    st.header("Data Quality Monitoring")
    st.markdown("*Automated Master Data Quality (MDQ) checks*")
    
    issues_df = load_data_quality_issues()
    
    if len(issues_df) > 0:
        # Summary metrics
        col1, col2, col3 = st.columns(3)
        with col1:
            st.metric("Total Issues", len(issues_df))
        with col2:
            st.metric("Potential Duplicates", issues_df['IS_POTENTIAL_DUPLICATE'].sum())
        with col3:
            st.metric("Missing Segments", issues_df['MISSING_SEGMENT'].sum())
        
        st.markdown("---")
        
        # Filter options
        st.subheader("🔍 Filter Issues")
        col1, col2 = st.columns(2)
        
        with col1:
            issue_type = st.selectbox(
                "Issue Type",
                ["All", "Potential Duplicates Only", "Missing Segments Only"]
            )
        
        with col2:
            country_filter = st.multiselect(
                "Country",
                options=sorted(issues_df['COUNTRY'].unique()),
                default=None
            )
        
        # Apply filters
        filtered_df = issues_df.copy()
        if issue_type == "Potential Duplicates Only":
            filtered_df = filtered_df[filtered_df['IS_POTENTIAL_DUPLICATE'] == True]
        elif issue_type == "Missing Segments Only":
            filtered_df = filtered_df[filtered_df['MISSING_SEGMENT'] == True]
        
        if country_filter:
            filtered_df = filtered_df[filtered_df['COUNTRY'].isin(country_filter)]
        
        # Display table
        st.subheader(f"📋 Issues to Review ({len(filtered_df)} records)")
        
        st.dataframe(
            filtered_df,
            use_container_width=True,
            column_config={
                "IS_POTENTIAL_DUPLICATE": st.column_config.CheckboxColumn("Duplicate?"),
                "MISSING_SEGMENT": st.column_config.CheckboxColumn("Missing Segment?")
            }
        )
        
        # Action buttons
        st.markdown("---")
        col1, col2, col3 = st.columns(3)
        with col1:
            if st.button("✅ Mark Selected as Resolved"):
                st.success("Issues marked as resolved!")
        with col2:
            if st.button("🔄 Merge Duplicates"):
                st.info("Duplicate merge workflow initiated...")
        with col3:
            if st.button("📧 Alert Data Steward"):
                st.warning("Email sent to data governance team")
    else:
        st.success("✨ No data quality issues found! All customers are clean.")

# ============================================================================
# PAGE 5: CUSTOMER GROUP UPLOAD
# ============================================================================
elif page == "📤 Customer Group Upload":
    st.header("Customer Group Mapping Upload")
    st.markdown("*Business users can upload and manage customer groupings without SQL knowledge*")
    
    # Instructions
    st.info("""
    📋 **Instructions:**
    1. Download the current mapping table as Excel (optional - to see existing data)
    2. Prepare your Excel file with the required columns
    3. Upload your file to replace or append to the existing mappings
    4. Review the changes before committing
    """)
    
    # Show current mappings
    st.subheader("📊 Current Mappings")
    
    current_mappings_query = """
    SELECT 
        MAPPING_ID,
        CUSTOMER_NAME,
        COUNTRY,
        BUSINESS_UNIT,
        CUSTOMER_TIER,
        ACCOUNT_MANAGER,
        PAYMENT_TERMS,
        CREDIT_LIMIT_EUR,
        IS_ACTIVE,
        EFFECTIVE_DATE,
        NOTES,
        UPLOADED_BY,
        UPLOADED_AT
    FROM INTEGRATION.CUSTOMER_GROUP_MAPPING
    ORDER BY UPLOADED_AT DESC
    """
    
    current_mappings = session.sql(current_mappings_query).to_pandas()
    
    col1, col2, col3 = st.columns(3)
    with col1:
        st.metric("Total Mappings", len(current_mappings))
    with col2:
        st.metric("Active Mappings", current_mappings['IS_ACTIVE'].sum())
    with col3:
        st.metric("Unique Countries", current_mappings['COUNTRY'].nunique())
    
    # Display current data
    st.dataframe(
        current_mappings,
        use_container_width=True,
        column_config={
            "IS_ACTIVE": st.column_config.CheckboxColumn("Active?"),
            "CREDIT_LIMIT_EUR": st.column_config.NumberColumn("Credit Limit", format="€%.2f"),
            "UPLOADED_AT": st.column_config.DatetimeColumn("Uploaded At", format="DD/MM/YYYY HH:mm")
        }
    )
    
    # Download current mappings
    st.markdown("---")
    col1, col2 = st.columns([1, 3])
    with col1:
        # Create Excel file for download
        output = io.BytesIO()
        with pd.ExcelWriter(output, engine='openpyxl') as writer:
            current_mappings.to_excel(writer, index=False, sheet_name='Customer_Mappings')
        excel_data = output.getvalue()
        
        st.download_button(
            label="📥 Download Current Mappings",
            data=excel_data,
            file_name=f"customer_mappings_{datetime.now().strftime('%Y%m%d_%H%M%S')}.xlsx",
            mime="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
        )
    
    # Upload section
    st.markdown("---")
    st.subheader("📤 Upload New Mappings")
    
    col1, col2 = st.columns([2, 1])
    
    with col1:
        uploaded_file = st.file_uploader(
            "Choose an Excel file",
            type=['xlsx', 'xls'],
            help="Upload an Excel file with columns: CUSTOMER_NAME, COUNTRY, BUSINESS_UNIT, CUSTOMER_TIER, ACCOUNT_MANAGER, PAYMENT_TERMS, CREDIT_LIMIT_EUR, IS_ACTIVE, EFFECTIVE_DATE, NOTES"
        )
    
    with col2:
        upload_mode = st.radio(
            "Upload Mode",
            ["Replace All", "Append Only", "Update Existing"],
            help="Replace All: Deletes existing data and uploads new. Append: Adds to existing. Update: Modifies matching records."
        )
    
    if uploaded_file is not None:
        try:
            # Read the uploaded Excel file
            df_upload = pd.read_excel(uploaded_file)
            
            st.success(f"✅ File uploaded successfully! Found {len(df_upload)} rows.")
            
            # Validate columns
            required_cols = ['CUSTOMER_NAME', 'BUSINESS_UNIT']
            optional_cols = ['COUNTRY', 'CUSTOMER_TIER', 'ACCOUNT_MANAGER', 'PAYMENT_TERMS', 
                           'CREDIT_LIMIT_EUR', 'IS_ACTIVE', 'EFFECTIVE_DATE', 'NOTES']
            
            missing_required = [col for col in required_cols if col not in df_upload.columns]
            
            if missing_required:
                st.error(f"❌ Missing required columns: {', '.join(missing_required)}")
            else:
                # Add missing optional columns with defaults
                for col in optional_cols:
                    if col not in df_upload.columns:
                        if col == 'IS_ACTIVE':
                            df_upload[col] = True
                        elif col == 'EFFECTIVE_DATE':
                            df_upload[col] = datetime.now().date()
                        else:
                            df_upload[col] = None
                
                # Preview the data
                st.subheader("📋 Preview Upload Data")
                st.dataframe(df_upload.head(10), use_container_width=True)
                
                # Data validation
                st.subheader("✅ Validation Checks")
                col1, col2, col3 = st.columns(3)
                
                with col1:
                    null_customer_names = df_upload['CUSTOMER_NAME'].isna().sum()
                    if null_customer_names > 0:
                        st.warning(f"⚠️ {null_customer_names} rows with NULL customer names")
                    else:
                        st.success("✅ All customer names present")
                
                with col2:
                    duplicate_rows = df_upload.duplicated(subset=['CUSTOMER_NAME', 'COUNTRY']).sum()
                    if duplicate_rows > 0:
                        st.warning(f"⚠️ {duplicate_rows} duplicate customer+country combinations")
                    else:
                        st.success("✅ No duplicates")
                
                with col3:
                    invalid_tiers = df_upload[
                        ~df_upload['CUSTOMER_TIER'].isin(['PLATINUM', 'GOLD', 'SILVER', 'BRONZE', None])
                    ]
                    if len(invalid_tiers) > 0:
                        st.warning(f"⚠️ {len(invalid_tiers)} invalid tiers")
                    else:
                        st.success("✅ All tiers valid")
                
                # Commit button
                st.markdown("---")
                col1, col2, col3 = st.columns([1, 1, 2])
                
                with col1:
                    if st.button("🚀 Commit to Snowflake", type="primary"):
                        with st.spinner("Uploading data to Snowflake..."):
                            try:
                                # Create Snowpark DataFrame
                                df_snowpark = session.create_dataframe(df_upload)
                                
                                if upload_mode == "Replace All":
                                    # Truncate and insert
                                    session.sql("TRUNCATE TABLE INTEGRATION.CUSTOMER_GROUP_MAPPING").collect()
                                    df_snowpark.write.mode("append").save_as_table(
                                        "INTEGRATION.CUSTOMER_GROUP_MAPPING",
                                        table_type=""
                                    )
                                    st.success(f"✅ Successfully replaced all mappings! {len(df_upload)} rows uploaded.")
                                
                                elif upload_mode == "Append Only":
                                    # Just append
                                    df_snowpark.write.mode("append").save_as_table(
                                        "INTEGRATION.CUSTOMER_GROUP_MAPPING",
                                        table_type=""
                                    )
                                    st.success(f"✅ Successfully appended {len(df_upload)} new rows!")
                                
                                else:  # Update Existing
                                    # This is more complex - need to merge
                                    # For demo purposes, we'll append and let unique constraint handle it
                                    st.info("Update mode: Please use 'Replace All' or 'Append Only' for now. Merge functionality coming soon!")
                                
                                # Clear cache to show updated data
                                st.cache_data.clear()
                                st.rerun()
                                
                            except Exception as e:
                                st.error(f"❌ Error uploading data: {str(e)}")
                
                with col2:
                    if st.button("🗑️ Cancel"):
                        st.warning("Upload cancelled")
                
                with col3:
                    st.info("💡 Tip: Use 'Replace All' for clean uploads, 'Append' for adding new customers")
        
        except Exception as e:
            st.error(f"❌ Error reading file: {str(e)}")
            st.info("Please ensure your Excel file has the correct format with required columns.")
    
    # Template download
    st.markdown("---")
    st.subheader("📝 Download Template")
    st.markdown("Need a template? Download this Excel template with the correct columns:")
    
    template_df = pd.DataFrame({
        'CUSTOMER_NAME': ['Example Corp%', 'Sample Ltd%', '%Restaurant%'],
        'COUNTRY': ['FR', 'UK', None],
        'BUSINESS_UNIT': ['RETAIL', 'WHOLESALE', 'FOODSERVICE'],
        'CUSTOMER_TIER': ['PLATINUM', 'GOLD', 'SILVER'],
        'ACCOUNT_MANAGER': ['John Smith', 'Jane Doe', None],
        'PAYMENT_TERMS': [45, 30, 60],
        'CREDIT_LIMIT_EUR': [500000, 250000, 50000],
        'IS_ACTIVE': [True, True, True],
        'EFFECTIVE_DATE': [datetime.now().date()] * 3,
        'NOTES': ['Example mapping', 'Another example', 'Pattern matching example']
    })
    
    template_output = io.BytesIO()
    with pd.ExcelWriter(template_output, engine='openpyxl') as writer:
        template_df.to_excel(writer, index=False, sheet_name='Template')
        # Add instructions sheet
        instructions_df = pd.DataFrame({
            'Column': ['CUSTOMER_NAME', 'COUNTRY', 'BUSINESS_UNIT', 'CUSTOMER_TIER', 'ACCOUNT_MANAGER', 
                      'PAYMENT_TERMS', 'CREDIT_LIMIT_EUR', 'IS_ACTIVE', 'EFFECTIVE_DATE', 'NOTES'],
            'Required': ['Yes', 'No', 'Yes', 'No', 'No', 'No', 'No', 'No', 'No', 'No'],
            'Description': [
                'Customer name or pattern (use % for wildcards)',
                'Country code (FR, UK, etc.) or leave empty for all countries',
                'RETAIL, WHOLESALE, or FOODSERVICE',
                'PLATINUM, GOLD, SILVER, or BRONZE',
                'Name of assigned account manager',
                'Payment terms in days (e.g., 30, 45, 60)',
                'Credit limit in EUR',
                'TRUE or FALSE (default: TRUE)',
                'When this mapping becomes effective (YYYY-MM-DD)',
                'Free text notes'
            ]
        })
        instructions_df.to_excel(writer, index=False, sheet_name='Instructions')
    
    template_data = template_output.getvalue()
    
    st.download_button(
        label="📥 Download Excel Template",
        data=template_data,
        file_name="customer_mapping_template.xlsx",
        mime="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
    )
    
    # Show impact of mappings
    st.markdown("---")
    st.subheader("📊 Mapping Impact")
    
    impact_query = """
    SELECT 
        BUSINESS_UNIT,
        CUSTOMER_TIER,
        COUNT(*) AS customer_count,
        COUNT(DISTINCT COUNTRY) AS countries
    FROM INTEGRATION.VW_CUSTOMER_WITH_GROUPS
    GROUP BY 1, 2
    ORDER BY 1, 2
    """
    
    impact_df = session.sql(impact_query).to_pandas()
    
    if len(impact_df) > 0:
        col1, col2 = st.columns(2)
        
        with col1:
            fig = px.sunburst(
                impact_df,
                path=['BUSINESS_UNIT', 'CUSTOMER_TIER'],
                values='CUSTOMER_COUNT',
                title='Customer Distribution by Business Unit & Tier'
            )
            st.plotly_chart(fig, use_container_width=True)
        
        with col2:
            fig = px.bar(
                impact_df,
                x='BUSINESS_UNIT',
                y='CUSTOMER_COUNT',
                color='CUSTOMER_TIER',
                title='Customers by Business Unit & Tier',
                barmode='stack'
            )
            st.plotly_chart(fig, use_container_width=True)

# ============================================================================
# FOOTER
# ============================================================================
st.markdown("---")
st.markdown(
    """
    <div style='text-align: center; color: #666; padding: 20px;'>
        <p><strong>Powered by Snowflake ❄️</strong> | Built with Streamlit</p>
        <p style='font-size: 0.9rem;'>Alpine Iced Bakes | Demo Environment | Data as of {}</p>
    </div>
    """.format(datetime.now().strftime("%Y-%m-%d %H:%M")),
    unsafe_allow_html=True
)

