"""
Alpine Iced Bakes - S&OP Planning Dashboard
Purchase-to-Product Pipeline Visibility
"""

import streamlit as st
from snowflake.snowpark.context import get_active_session
import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
import io
from datetime import datetime

st.set_page_config(
    page_title="Alpine Iced Bakes | S&OP Planning",
    page_icon="🏭",
    layout="wide",
    initial_sidebar_state="expanded"
)

st.markdown("""
<style>
    .main-header {font-size:2.5rem;font-weight:700;color:#29B5E8;margin-bottom:0.5rem;}
    .sub-header {font-size:1.2rem;color:#666;margin-bottom:2rem;}
    .metric-card {background:linear-gradient(135deg,#29B5E8 0%,#1E88E5 100%);padding:1.5rem;border-radius:10px;color:white;box-shadow:0 4px 6px rgba(0,0,0,0.1);}
    .stTabs [data-baseweb="tab-list"] {gap:8px;}
    .stTabs [data-baseweb="tab"] {height:50px;padding-left:20px;padding-right:20px;background-color:#f0f2f6;border-radius:5px 5px 0 0;}
    .stTabs [aria-selected="true"] {background-color:#29B5E8;color:white;}
    .kpi-row {display:flex;gap:16px;margin-bottom:24px;}
</style>
""", unsafe_allow_html=True)


@st.cache_resource
def get_session():
    return get_active_session()

session = get_session()

@st.cache_data(ttl=300)
def run_query(sql):
    df = session.sql(sql).to_pandas()
    import decimal
    for col in df.columns:
        if df[col].apply(lambda x: isinstance(x, decimal.Decimal)).any():
            df[col] = df[col].astype(float)
    return df


col1, col2 = st.columns([3, 1])
with col1:
    st.markdown('<div class="main-header">🏭 S&OP Planning Dashboard</div>', unsafe_allow_html=True)
    st.markdown('<div class="sub-header">Purchase-to-Product Pipeline | Alpine Iced Bakes</div>', unsafe_allow_html=True)
with col2:
    st.markdown("**Powered by Snowflake** ❄️")

tabs = st.tabs([
    "📊 Demand vs Supply",
    "🔗 Lot Traceability",
    "⚙️ Machine Performance",
    "📋 Production Planning",
    "🚨 Recall Readiness",
    "📝 S&OP Workbench"
])

# ============================================================================
# TAB 1: DEMAND VS SUPPLY
# ============================================================================
with tabs[0]:
    st.subheader("Supply & Production Flow")

    df_sop = run_query("SELECT * FROM CONSUMPTION.DT_SOP_DEMAND_SUPPLY ORDER BY PERIOD_MONTH")
    if df_sop.empty:
        st.warning("No demand/supply data available.")
    else:
        df_sop["PERIOD_MONTH"] = pd.to_datetime(df_sop["PERIOD_MONTH"])

        col_filter1, col_filter2 = st.columns(2)
        with col_filter1:
            cats = ["All"] + sorted(df_sop["MATERIAL_CATEGORY"].dropna().unique().tolist())
            sel_cat = st.selectbox("Material Category", cats, key="sop_cat")
        with col_filter2:
            plants = ["All"] + sorted(df_sop["PLANT"].dropna().unique().tolist())
            sel_plant = st.selectbox("Plant", plants, key="sop_plant")

        df_f = df_sop.copy()
        if sel_cat != "All":
            df_f = df_f[df_f["MATERIAL_CATEGORY"] == sel_cat]
        if sel_plant != "All":
            df_f = df_f[df_f["PLANT"] == sel_plant]

        kpi1, kpi2, kpi3, kpi4 = st.columns(4)
        supply_df = df_f[df_f["FLOW_TYPE"] == "SUPPLY"]
        prod_df = df_f[df_f["FLOW_TYPE"] == "PRODUCTION"]
        kpi1.metric("Total Supply (PO qty)", f"{supply_df['TOTAL_QTY_KG'].sum():,.0f} kg")
        kpi2.metric("Total Production", f"{prod_df['TOTAL_QTY_KG'].sum():,.0f} units")
        kpi3.metric("PO Spend", f"€{supply_df['TOTAL_VALUE_EUR'].sum():,.0f}")
        kpi4.metric("Avg Lead Time", f"{supply_df['AVG_LEAD_TIME_DAYS'].mean():.0f} days")

        fig_timeline = px.bar(
            df_f, x="PERIOD_MONTH", y="TOTAL_QTY_KG", color="FLOW_TYPE",
            barmode="group",
            title="Supply vs Production Volume by Month",
            labels={"TOTAL_QTY_KG": "Quantity", "PERIOD_MONTH": "Month"},
            color_discrete_map={"SUPPLY": "#29B5E8", "PRODUCTION": "#FF6B6B"}
        )
        fig_timeline.update_layout(height=400)
        st.plotly_chart(fig_timeline, use_container_width=True)

        c1, c2 = st.columns(2)
        with c1:
            if not supply_df.empty:
                cat_spend = supply_df.groupby("MATERIAL_CATEGORY")["TOTAL_VALUE_EUR"].sum().reset_index()
                fig_pie = px.pie(cat_spend, values="TOTAL_VALUE_EUR", names="MATERIAL_CATEGORY",
                                 title="Procurement Spend by Category")
                st.plotly_chart(fig_pie, use_container_width=True)
        with c2:
            if not supply_df.empty:
                lt = supply_df.groupby("MATERIAL_CATEGORY")["AVG_LEAD_TIME_DAYS"].mean().reset_index()
                fig_lt = px.bar(lt, x="MATERIAL_CATEGORY", y="AVG_LEAD_TIME_DAYS",
                                title="Avg Lead Time by Material Category",
                                color="AVG_LEAD_TIME_DAYS", color_continuous_scale="RdYlGn_r")
                st.plotly_chart(fig_lt, use_container_width=True)


# ============================================================================
# TAB 2: LOT TRACEABILITY
# ============================================================================
with tabs[1]:
    st.subheader("Lot Genealogy: Raw Material → Production → Finished Good")

    mode = st.radio("Search by", ["Finished Good Lot", "Raw Material Lot", "Production Batch"], horizontal=True)

    df_lots = run_query("""
        SELECT DISTINCT FINISHED_GOOD_LOT, RAW_MATERIAL_LOT, PRODUCTION_BATCH,
               FINISHED_MATERIAL, FINISHED_MATERIAL_NAME, RAW_MATERIAL_ID, RAW_MATERIAL_NAME,
               MACHINE_ID, MACHINE_NAME, MACHINE_VERSION, PLANT, PRODUCTION_DATE,
               SUPPLIER_NAME, SUPPLIER_COUNTRY, PO_NUMBER, PO_DATE,
               RAW_MATERIAL_QTY_USED, FINISHED_GOODS_QTY_PRODUCED, DAYS_PO_TO_PRODUCTION
        FROM CONSUMPTION.DT_LOT_GENEALOGY
        ORDER BY PRODUCTION_DATE DESC
    """)

    if not df_lots.empty:
        if mode == "Finished Good Lot":
            lot_options = sorted(df_lots["FINISHED_GOOD_LOT"].dropna().unique().tolist())
            sel_lot = st.selectbox("Select Finished Good Lot", lot_options[:200])
            trace = df_lots[df_lots["FINISHED_GOOD_LOT"] == sel_lot]
        elif mode == "Raw Material Lot":
            lot_options = sorted(df_lots["RAW_MATERIAL_LOT"].dropna().unique().tolist())
            sel_lot = st.selectbox("Select Raw Material Lot", lot_options[:200])
            trace = df_lots[df_lots["RAW_MATERIAL_LOT"] == sel_lot]
        else:
            lot_options = sorted(df_lots["PRODUCTION_BATCH"].dropna().unique().tolist())
            sel_lot = st.selectbox("Select Production Batch", lot_options[:200])
            trace = df_lots[df_lots["PRODUCTION_BATCH"] == sel_lot]

        if not trace.empty:
            st.markdown("#### Trace Chain")

            m1, m2, m3, m4 = st.columns(4)
            m1.metric("Raw Material Lots", trace["RAW_MATERIAL_LOT"].nunique())
            m2.metric("Finished Good Lots", trace["FINISHED_GOOD_LOT"].nunique())
            m3.metric("Machine Used", trace["MACHINE_ID"].iloc[0])
            m4.metric("Avg PO→Production", f"{trace['DAYS_PO_TO_PRODUCTION'].mean():.0f} days")

            st.markdown("##### Supplier → Raw Material → Production → Output")
            display_cols = [
                "SUPPLIER_NAME", "RAW_MATERIAL_NAME", "RAW_MATERIAL_LOT",
                "MACHINE_NAME", "MACHINE_VERSION", "PRODUCTION_BATCH",
                "FINISHED_MATERIAL_NAME", "FINISHED_GOOD_LOT",
                "PRODUCTION_DATE", "RAW_MATERIAL_QTY_USED"
            ]
            st.dataframe(trace[display_cols], use_container_width=True, height=400)

            fig_sankey_data = trace.groupby(
                ["SUPPLIER_NAME", "RAW_MATERIAL_NAME", "MACHINE_NAME", "FINISHED_MATERIAL_NAME"]
            )["RAW_MATERIAL_QTY_USED"].sum().reset_index()

            if len(fig_sankey_data) > 0:
                all_nodes = list(set(
                    fig_sankey_data["SUPPLIER_NAME"].tolist() +
                    fig_sankey_data["RAW_MATERIAL_NAME"].tolist() +
                    fig_sankey_data["MACHINE_NAME"].tolist() +
                    fig_sankey_data["FINISHED_MATERIAL_NAME"].tolist()
                ))
                node_idx = {n: i for i, n in enumerate(all_nodes)}
                sources, targets, values = [], [], []
                for _, row in fig_sankey_data.iterrows():
                    sources.append(node_idx[row["SUPPLIER_NAME"]])
                    targets.append(node_idx[row["RAW_MATERIAL_NAME"]])
                    values.append(float(row["RAW_MATERIAL_QTY_USED"]))
                    sources.append(node_idx[row["RAW_MATERIAL_NAME"]])
                    targets.append(node_idx[row["MACHINE_NAME"]])
                    values.append(float(row["RAW_MATERIAL_QTY_USED"]))
                    sources.append(node_idx[row["MACHINE_NAME"]])
                    targets.append(node_idx[row["FINISHED_MATERIAL_NAME"]])
                    values.append(float(row["RAW_MATERIAL_QTY_USED"]))

                fig_sankey = go.Figure(data=[go.Sankey(
                    node=dict(pad=15, thickness=20, label=all_nodes,
                              color=["#29B5E8"] * len(all_nodes)),
                    link=dict(source=sources, target=targets, value=values,
                              color="rgba(41,181,232,0.3)")
                )])
                fig_sankey.update_layout(title="Material Flow (Sankey)", height=450)
                st.plotly_chart(fig_sankey, use_container_width=True)

# ============================================================================
# TAB 3: MACHINE PERFORMANCE
# ============================================================================
with tabs[2]:
    st.subheader("Machine Version Performance Comparison")

    df_mach = run_query("SELECT * FROM CONSUMPTION.DT_MACHINE_PERFORMANCE ORDER BY PRODUCTION_MONTH")
    if df_mach.empty:
        st.warning("No machine performance data.")
    else:
        df_mach["PRODUCTION_MONTH"] = pd.to_datetime(df_mach["PRODUCTION_MONTH"])
        bases = sorted(df_mach["MACHINE_BASE_NAME"].dropna().unique().tolist())
        sel_base = st.selectbox("Machine Family", bases)
        df_mb = df_mach[df_mach["MACHINE_BASE_NAME"] == sel_base]

        c1, c2 = st.columns(2)
        with c1:
            fig_yield = px.line(
                df_mb, x="PRODUCTION_MONTH", y="AVG_YIELD_PCT",
                color="MACHINE_VERSION", markers=True,
                title=f"Yield % by Version - {sel_base}",
                labels={"AVG_YIELD_PCT": "Yield %", "PRODUCTION_MONTH": "Month"}
            )
            fig_yield.add_hline(y=96, line_dash="dash", line_color="red", annotation_text="Target 96%")
            st.plotly_chart(fig_yield, use_container_width=True)
        with c2:
            fig_tp = px.line(
                df_mb, x="PRODUCTION_MONTH", y="THROUGHPUT_UNITS_PER_HR",
                color="MACHINE_VERSION", markers=True,
                title=f"Throughput (units/hr) - {sel_base}",
                labels={"THROUGHPUT_UNITS_PER_HR": "Units/hr"}
            )
            st.plotly_chart(fig_tp, use_container_width=True)

        c3, c4 = st.columns(2)
        with c3:
            fig_batch = px.bar(
                df_mb, x="PRODUCTION_MONTH", y="BATCH_COUNT", color="MACHINE_VERSION",
                barmode="group", title=f"Batch Count by Version - {sel_base}"
            )
            st.plotly_chart(fig_batch, use_container_width=True)
        with c4:
            version_summary = df_mb.groupby("MACHINE_VERSION").agg(
                TOTAL_BATCHES=("BATCH_COUNT", "sum"),
                AVG_YIELD=("AVG_YIELD_PCT", "mean"),
                AVG_THROUGHPUT=("THROUGHPUT_UNITS_PER_HR", "mean"),
                TOTAL_OUTPUT=("TOTAL_ACTUAL_QTY", "sum")
            ).reset_index().round(1)
            st.markdown("##### Version Summary")
            st.dataframe(version_summary, use_container_width=True)

# ============================================================================
# TAB 4: PRODUCTION PLANNING
# ============================================================================
with tabs[3]:
    st.subheader("Production Planning Overview")

    df_wo = run_query("""
        SELECT WORK_ORDER_NUMBER, FINISHED_MATERIAL, BATCH_ID, PLANT,
               START_DATE, END_DATE, PLANNED_QTY, ACTUAL_QTY, OUTPUT_LOT,
               YIELD_PCT, DURATION_HOURS, MACHINE_VERSION, MACHINE_NAME, MACHINE_BASE_NAME
        FROM INTEGRATION.FACT_WORK_ORDER
        ORDER BY START_DATE DESC
    """)

    if not df_wo.empty:
        df_wo["START_DATE"] = pd.to_datetime(df_wo["START_DATE"])

        cf1, cf2, cf3 = st.columns(3)
        with cf1:
            products = ["All"] + sorted(df_wo["FINISHED_MATERIAL"].dropna().unique().tolist())
            sel_prod = st.selectbox("Product", products, key="pp_prod")
        with cf2:
            pp_plants = ["All"] + sorted(df_wo["PLANT"].dropna().unique().tolist())
            sel_pp_plant = st.selectbox("Plant", pp_plants, key="pp_plant")
        with cf3:
            date_range = st.date_input(
                "Date Range",
                value=(df_wo["START_DATE"].min().date(), df_wo["START_DATE"].max().date()),
                key="pp_dates"
            )

        df_pp = df_wo.copy()
        if sel_prod != "All":
            df_pp = df_pp[df_pp["FINISHED_MATERIAL"] == sel_prod]
        if sel_pp_plant != "All":
            df_pp = df_pp[df_pp["PLANT"] == sel_pp_plant]
        if len(date_range) == 2:
            df_pp = df_pp[(df_pp["START_DATE"].dt.date >= date_range[0]) & (df_pp["START_DATE"].dt.date <= date_range[1])]

        k1, k2, k3, k4 = st.columns(4)
        k1.metric("Work Orders", f"{len(df_pp):,}")
        k2.metric("Total Output", f"{df_pp['ACTUAL_QTY'].sum():,.0f}")
        k3.metric("Avg Yield", f"{df_pp['YIELD_PCT'].mean():.1f}%")
        k4.metric("Avg Duration", f"{df_pp['DURATION_HOURS'].mean():.1f} hrs")

        df_pp["MONTH"] = df_pp["START_DATE"].dt.to_period("M").astype(str)
        monthly = df_pp.groupby(["MONTH", "FINISHED_MATERIAL"]).agg(
            TOTAL_OUTPUT=("ACTUAL_QTY", "sum"),
            AVG_YIELD=("YIELD_PCT", "mean")
        ).reset_index()

        fig_prod = px.bar(
            monthly, x="MONTH", y="TOTAL_OUTPUT", color="FINISHED_MATERIAL",
            title="Monthly Production Output by Product",
            labels={"TOTAL_OUTPUT": "Units Produced"}
        )
        fig_prod.update_layout(height=450)
        st.plotly_chart(fig_prod, use_container_width=True)

        st.markdown("##### Recent Work Orders")
        st.dataframe(df_pp.head(50), use_container_width=True, height=300)

# ============================================================================
# TAB 5: RECALL READINESS
# ============================================================================
with tabs[4]:
    st.subheader("Recall Impact Simulator")
    st.markdown("Simulate a recall: select a raw material lot to see all affected finished goods, batches, and customers.")

    df_trace_all = run_query("""
        SELECT RAW_MATERIAL_LOT, RAW_MATERIAL_NAME, SUPPLIER_NAME,
               PRODUCTION_BATCH, FINISHED_GOOD_LOT, FINISHED_MATERIAL_NAME,
               MACHINE_ID, MACHINE_VERSION, PLANT, PRODUCTION_DATE,
               RAW_MATERIAL_QTY_USED, FINISHED_GOODS_QTY_PRODUCED
        FROM CONSUMPTION.DT_LOT_GENEALOGY
        ORDER BY PRODUCTION_DATE DESC
    """)

    if not df_trace_all.empty:
        rm_lots = sorted(df_trace_all["RAW_MATERIAL_LOT"].dropna().unique().tolist())
        recall_lot = st.selectbox("Select Raw Material Lot for Recall Simulation", rm_lots[:300], key="recall_lot")
        affected = df_trace_all[df_trace_all["RAW_MATERIAL_LOT"] == recall_lot]

        if not affected.empty:
            st.error(f"**RECALL IMPACT** for lot `{recall_lot}`")
            r1, r2, r3, r4 = st.columns(4)
            r1.metric("Affected FG Lots", affected["FINISHED_GOOD_LOT"].nunique())
            r2.metric("Affected Batches", affected["PRODUCTION_BATCH"].nunique())
            r3.metric("Products Impacted", affected["FINISHED_MATERIAL_NAME"].nunique())
            r4.metric("Total FG Units at Risk", f"{affected['FINISHED_GOODS_QTY_PRODUCED'].sum():,.0f}")

            st.markdown("##### Affected Finished Goods")
            impact = affected.groupby("FINISHED_MATERIAL_NAME").agg(
                LOTS=("FINISHED_GOOD_LOT", "nunique"),
                TOTAL_UNITS=("FINISHED_GOODS_QTY_PRODUCED", "sum"),
                EARLIEST=("PRODUCTION_DATE", "min"),
                LATEST=("PRODUCTION_DATE", "max")
            ).reset_index()
            st.dataframe(impact, use_container_width=True)

            st.markdown("##### Full Trace Detail")
            st.dataframe(affected, use_container_width=True, height=400)

            csv = affected.to_csv(index=False)
            st.download_button("📥 Download Recall Report (CSV)", csv, f"recall_{recall_lot}.csv", "text/csv")

# ============================================================================
# TAB 6: S&OP WORKBENCH
# ============================================================================
with tabs[5]:
    st.subheader("S&OP Workbench")
    st.markdown("Editable grids, pivot tables, Excel import/export, and what-if simulation for the S&OP lead.")

    wb_sub = st.tabs(["📊 Editable Grid", "🔀 Pivot Table", "📂 Excel Import/Export", "🧮 What-If Simulation"])

    # ---- Editable Grid ----
    with wb_sub[0]:
        st.markdown("#### Supply Plan Override")
        st.caption("Edit cells directly. Changes are saved to Snowflake when you click 'Save Overrides'.")

        df_supply = run_query("""
            SELECT
                fpo.DELIVERY_DATE AS PERIOD,
                drm.MATERIAL_CATEGORY,
                fpo.PLANT,
                SUM(fpo.QTY) AS TOTAL_QTY,
                SUM(fpo.NET_AMOUNT_EUR) AS TOTAL_VALUE_EUR,
                ROUND(AVG(fpo.LEAD_TIME_DAYS), 0) AS AVG_LEAD_TIME
            FROM INTEGRATION.FACT_PURCHASE_ORDER fpo
            LEFT JOIN INTEGRATION.DIM_RAW_MATERIAL drm ON fpo.RAW_MATERIAL_KEY = drm.RAW_MATERIAL_KEY
            WHERE fpo.DELIVERY_DATE >= '2024-01-01'
            GROUP BY 1, 2, 3
            ORDER BY 1 DESC
            LIMIT 200
        """)

        if not df_supply.empty:
            df_supply["ADJUSTED_QTY"] = df_supply["TOTAL_QTY"]
            df_supply["ADJUSTMENT_REASON"] = ""

            _editor_kwargs = dict(num_rows="fixed", use_container_width=True, height=400, key="supply_editor")
            if hasattr(st, "data_editor"):
                edited = st.data_editor(
                    df_supply,
                    column_config={
                        "PERIOD": st.column_config.DateColumn("Period", disabled=True),
                        "MATERIAL_CATEGORY": st.column_config.TextColumn("Category", disabled=True),
                        "PLANT": st.column_config.TextColumn("Plant", disabled=True),
                        "TOTAL_QTY": st.column_config.NumberColumn("Original Qty", disabled=True, format="%.0f"),
                        "TOTAL_VALUE_EUR": st.column_config.NumberColumn("Value (EUR)", disabled=True, format="€%.0f"),
                        "AVG_LEAD_TIME": st.column_config.NumberColumn("Lead Time", disabled=True),
                        "ADJUSTED_QTY": st.column_config.NumberColumn("Adjusted Qty", format="%.0f"),
                        "ADJUSTMENT_REASON": st.column_config.SelectboxColumn(
                            "Reason",
                            options=["", "Demand increase", "Supplier constraint", "Quality hold", "Seasonal adjustment", "Cost optimization"],
                        ),
                    },
                    **_editor_kwargs,
                )
            elif hasattr(st, "experimental_data_editor"):
                edited = st.experimental_data_editor(df_supply, **_editor_kwargs)
            else:
                st.dataframe(df_supply, use_container_width=True, height=400)
                edited = df_supply.copy()

            if st.button("💾 Save Overrides to Snowflake", key="save_overrides"):
                changes = edited[edited["ADJUSTED_QTY"] != edited["TOTAL_QTY"]]
                if changes.empty:
                    st.info("No changes detected.")
                else:
                    for _, row in changes.iterrows():
                        reason = str(row["ADJUSTMENT_REASON"]).replace("'", "''")
                        cat = str(row["MATERIAL_CATEGORY"]).replace("'", "''")
                        plant = str(row["PLANT"]).replace("'", "''")
                        session.sql(f"""
                            INSERT INTO CONSUMPTION.SOP_PLAN_OVERRIDES
                            (PLAN_TYPE, PRODUCT_GROUP, PLANT, PERIOD_MONTH, ORIGINAL_QTY, ADJUSTED_QTY, ADJUSTMENT_REASON)
                            VALUES ('SUPPLY', '{cat}', '{plant}', '{row["PERIOD"]}', {float(row['TOTAL_QTY'])}, {float(row['ADJUSTED_QTY'])}, '{reason}')
                        """).collect()
                    st.success(f"✅ Saved {len(changes)} overrides to Snowflake!")
                    st.cache_data.clear()

    # ---- Pivot Table ----
    with wb_sub[1]:
        st.markdown("#### Dynamic Pivot Table")

        df_pivot_src = run_query("""
            SELECT
                DATE_TRUNC('month', fpo.DELIVERY_DATE)::DATE AS MONTH,
                drm.MATERIAL_CATEGORY,
                ds.SUPPLIER_NAME,
                ds.COUNTRY AS SUPPLIER_COUNTRY,
                fpo.PLANT,
                fpo.QTY,
                fpo.NET_AMOUNT_EUR,
                fpo.LEAD_TIME_DAYS
            FROM INTEGRATION.FACT_PURCHASE_ORDER fpo
            LEFT JOIN INTEGRATION.DIM_RAW_MATERIAL drm ON fpo.RAW_MATERIAL_KEY = drm.RAW_MATERIAL_KEY
            LEFT JOIN INTEGRATION.DIM_SUPPLIER ds ON fpo.SUPPLIER_KEY = ds.SUPPLIER_KEY
        """)

        if not df_pivot_src.empty:
            c1, c2, c3 = st.columns(3)
            with c1:
                pivot_rows = st.multiselect("Rows", df_pivot_src.columns.tolist(), default=["MATERIAL_CATEGORY"], key="pv_rows")
            with c2:
                pivot_cols = st.selectbox("Columns", [None] + df_pivot_src.columns.tolist(), key="pv_cols")
            with c3:
                pivot_vals = st.selectbox("Values", ["QTY", "NET_AMOUNT_EUR", "LEAD_TIME_DAYS"], key="pv_vals")
                pivot_agg = st.selectbox("Aggregation", ["sum", "mean", "count", "min", "max"], key="pv_agg")

            if pivot_rows:
                pv = pd.pivot_table(
                    df_pivot_src,
                    values=pivot_vals,
                    index=pivot_rows,
                    columns=pivot_cols if pivot_cols else None,
                    aggfunc=pivot_agg,
                    fill_value=0,
                    margins=True,
                    margins_name="TOTAL"
                )
                st.dataframe(pv.style.format("{:,.1f}"), use_container_width=True, height=500)

                csv_pv = pv.to_csv()
                st.download_button("📥 Download Pivot as CSV", csv_pv, "pivot_export.csv", "text/csv")

    # ---- Excel Import / Export ----
    with wb_sub[2]:
        st.markdown("#### Excel Import / Export")

        c_imp, c_exp = st.columns(2)
        with c_exp:
            st.markdown("##### Export to Excel")
            export_table = st.selectbox("Select data to export", [
                "DT_SOP_DEMAND_SUPPLY", "DT_LOT_GENEALOGY", "DT_MACHINE_PERFORMANCE",
                "FACT_PURCHASE_ORDER", "FACT_WORK_ORDER"
            ], key="export_tbl")

            if st.button("Generate Excel", key="gen_xlsx"):
                schema = "CONSUMPTION" if export_table.startswith("DT_") else "INTEGRATION"
                df_export = run_query(f"SELECT * FROM {schema}.{export_table} LIMIT 10000")
                buffer = io.BytesIO()
                with pd.ExcelWriter(buffer, engine="openpyxl") as writer:
                    df_export.to_excel(writer, index=False, sheet_name=export_table)
                st.download_button(
                    f"📥 Download {export_table}.xlsx",
                    buffer.getvalue(),
                    f"{export_table}.xlsx",
                    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                )

        with c_imp:
            st.markdown("##### Import from Excel")
            uploaded = st.file_uploader("Upload Excel file", type=["xlsx", "xls", "csv"], key="upload_xl")
            if uploaded:
                if uploaded.name.endswith(".csv"):
                    df_uploaded = pd.read_csv(uploaded)
                else:
                    df_uploaded = pd.read_excel(uploaded)
                st.success(f"Loaded {len(df_uploaded)} rows, {len(df_uploaded.columns)} columns")
                st.dataframe(df_uploaded.head(50), use_container_width=True)
                st.info("Preview only. Use the Editable Grid tab to make and save changes.")

    # ---- What-If Simulation ----
    with wb_sub[3]:
        st.markdown("#### What-If Scenario Simulation")
        st.caption("Adjust parameters to see cascading impact on supply chain.")

        col_s1, col_s2, col_s3, col_s4 = st.columns(4)
        with col_s1:
            demand_pct = st.slider("Demand Change %", -50, 100, 0, 5, key="wi_demand")
        with col_s2:
            delay_days = st.slider("Supplier Delay (days)", 0, 30, 0, 1, key="wi_delay")
        with col_s3:
            downtime_hrs = st.slider("Machine Downtime (hrs/month)", 0, 168, 0, 8, key="wi_downtime")
        with col_s4:
            price_pct = st.slider("Raw Material Price Change %", -30, 50, 0, 5, key="wi_price")

        df_base = run_query("""
            SELECT MATERIAL_CATEGORY, PLANT,
                   SUM(TOTAL_QTY_KG) AS BASE_SUPPLY_QTY,
                   SUM(TOTAL_VALUE_EUR) AS BASE_SPEND,
                   AVG(AVG_LEAD_TIME_DAYS) AS BASE_LEAD_TIME
            FROM CONSUMPTION.DT_SOP_DEMAND_SUPPLY
            WHERE FLOW_TYPE = 'SUPPLY' AND PERIOD_MONTH >= '2024-01-01'
            GROUP BY 1, 2
        """)

        if not df_base.empty:
            sim = df_base.copy()
            sim["ADJ_SUPPLY_QTY"] = sim["BASE_SUPPLY_QTY"] * (1 + demand_pct / 100)
            sim["ADJ_LEAD_TIME"] = sim["BASE_LEAD_TIME"] + delay_days
            sim["ADJ_SPEND"] = sim["BASE_SPEND"] * (1 + demand_pct / 100) * (1 + price_pct / 100)

            avail_hrs = 720 - downtime_hrs
            capacity_factor = max(avail_hrs / 720, 0.1)
            sim["CAPACITY_CONSTRAINED_QTY"] = sim["ADJ_SUPPLY_QTY"] * capacity_factor
            sim["GAP"] = sim["ADJ_SUPPLY_QTY"] - sim["CAPACITY_CONSTRAINED_QTY"]

            g1, g2, g3 = st.columns(3)
            total_gap = sim["GAP"].sum()
            spend_delta = sim["ADJ_SPEND"].sum() - sim["BASE_SPEND"].sum()
            lt_delta = delay_days

            g1.metric("Supply Gap", f"{total_gap:,.0f} kg", delta=f"{total_gap:+,.0f}", delta_color="inverse")
            g2.metric("Spend Impact", f"€{sim['ADJ_SPEND'].sum():,.0f}", delta=f"€{spend_delta:+,.0f}", delta_color="inverse")
            g3.metric("Lead Time Impact", f"{sim['ADJ_LEAD_TIME'].mean():.0f} days", delta=f"+{lt_delta} days", delta_color="inverse")

            fig_sim = go.Figure()
            fig_sim.add_trace(go.Bar(name="Base Supply", x=sim["MATERIAL_CATEGORY"], y=sim["BASE_SUPPLY_QTY"], marker_color="#29B5E8"))
            fig_sim.add_trace(go.Bar(name="Adjusted Demand", x=sim["MATERIAL_CATEGORY"], y=sim["ADJ_SUPPLY_QTY"], marker_color="#FF6B6B"))
            fig_sim.add_trace(go.Bar(name="Capacity Constrained", x=sim["MATERIAL_CATEGORY"], y=sim["CAPACITY_CONSTRAINED_QTY"], marker_color="#FFA726"))
            fig_sim.update_layout(barmode="group", title="Scenario Impact by Category", height=400)
            st.plotly_chart(fig_sim, use_container_width=True)

            scenario_name = st.text_input("Scenario Name", key="wi_name")
            if st.button("💾 Save Scenario", key="save_scenario") and scenario_name:
                safe_name = scenario_name.replace("'", "''")
                desc = f"Demand:{demand_pct}%, Delay:{delay_days}d, Downtime:{downtime_hrs}h, Price:{price_pct}%"
                session.sql(f"""
                    INSERT INTO CONSUMPTION.SOP_SCENARIOS
                    (SCENARIO_NAME, DESCRIPTION, DEMAND_CHANGE_PCT, SUPPLIER_DELAY_DAYS,
                     MACHINE_DOWNTIME_HRS, RAW_MATERIAL_PRICE_CHANGE_PCT)
                    VALUES ('{safe_name}', '{desc}', {demand_pct}, {delay_days}, {downtime_hrs}, {price_pct})
                """).collect()
                st.success(f"✅ Scenario '{scenario_name}' saved!")

st.markdown("---")
st.caption("Powered by Snowflake ❄️ | Alpine Iced Bakes S&OP Demo")
