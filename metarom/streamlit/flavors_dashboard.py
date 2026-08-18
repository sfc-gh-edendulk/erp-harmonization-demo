import streamlit as st
import pandas as pd
from snowflake.snowpark.context import get_active_session

st.set_page_config(page_title="Alpine Flavors - Tableau de Bord", layout="wide")

session = get_active_session()

st.title("Alpine Flavors - Tableau de Bord Operations")
st.caption("Division Aromes & Caramels | Donnees consolidees en temps reel")

tab1, tab2, tab3, tab4, tab5 = st.tabs([
    "Vue d'ensemble",
    "Risque Supply Chain",
    "Rotation des Stocks",
    "Performance Fournisseurs",
    "Pipeline R&D"
])

# =============================================================================
# Tab 1: Vue d'ensemble (KPIs)
# =============================================================================
with tab1:
    kpi = session.sql("""
        SELECT * FROM ALPINE_ICED.FLAVORS_CONSUMPTION.DT_KPI_OVERVIEW
    """).to_pandas()

    if not kpi.empty:
        row = kpi.iloc[0]
        col1, col2, col3, col4, col5 = st.columns(5)
        col1.metric("Formulations actives", int(row["FORMULATIONS_ACTIVES"]))
        col2.metric("Ingredients a risque", int(row["INGREDIENTS_A_RISQUE"]))
        col3.metric("Score risque moyen", f"{row['SCORE_RISQUE_MOYEN']:.0f}/100")
        col4.metric("CA 12 mois", f"{row['CA_12_MOIS_EUR']:,.0f} EUR")
        col5.metric("Rendement moyen", f"{row['RENDEMENT_MOYEN_3M']:.1f}%")

        st.divider()
        col_a, col_b = st.columns(2)
        with col_a:
            st.metric("Stock total", f"{row['VALEUR_STOCK_TOTAL_EUR']:,.0f} EUR")
        with col_b:
            col_b1, col_b2 = st.columns(2)
            col_b1.metric("Rupture imminente", int(row["INGREDIENTS_RUPTURE_IMMINENTE"]))
            col_b2.metric("Surstock", int(row["INGREDIENTS_SURSTOCK"]))

    st.divider()
    st.subheader("Formulations les plus exposees")
    top_risk = session.sql("""
        SELECT formulation_nom, type_produit, client_cible,
               risque_max_ingredient, ca_12_mois_eur, ingredients_a_risque
        FROM ALPINE_ICED.FLAVORS_CONSUMPTION.DT_FORMULATION_RISQUE
        WHERE niveau_risque_global IN ('CRITIQUE', 'ELEVE')
        ORDER BY risque_max_ingredient DESC
        LIMIT 10
    """).to_pandas()
    st.dataframe(top_risk, use_container_width=True, hide_index=True)

# =============================================================================
# Tab 2: Risque Supply Chain
# =============================================================================
with tab2:
    st.subheader("Heatmap Risque Supply Chain")
    risk_data = session.sql("""
        SELECT ingredient_nom, famille, fournisseur_nom, fournisseur_pays,
               score_risque, variation_prix_3m_pct, indice_volatilite,
               delai_moyen_jours, note_fiabilite, nb_formulations_actives
        FROM ALPINE_ICED.FLAVORS_CONSUMPTION.DT_RISQUE_SUPPLY_CHAIN
        WHERE score_risque > 0
        ORDER BY score_risque DESC
    """).to_pandas()

    col1, col2 = st.columns([1, 2])
    with col1:
        famille_filter = st.multiselect(
            "Filtrer par famille",
            options=sorted(risk_data["FAMILLE"].unique()),
            default=[]
        )

    if famille_filter:
        risk_data = risk_data[risk_data["FAMILLE"].isin(famille_filter)]

    st.bar_chart(
        risk_data.head(20).set_index("INGREDIENT_NOM")["SCORE_RISQUE"],
        use_container_width=True
    )

    st.subheader("Detail des ingredients a risque")
    st.dataframe(
        risk_data[["INGREDIENT_NOM", "FAMILLE", "FOURNISSEUR_NOM", "FOURNISSEUR_PAYS",
                   "SCORE_RISQUE", "VARIATION_PRIX_3M_PCT", "INDICE_VOLATILITE",
                   "NB_FORMULATIONS_ACTIVES"]],
        use_container_width=True,
        hide_index=True
    )

# =============================================================================
# Tab 3: Rotation des Stocks
# =============================================================================
with tab3:
    st.subheader("Etat des Stocks par Statut de Rotation")
    stock_data = session.sql("""
        SELECT statut_rotation, COUNT(*) AS nb_ingredients,
               SUM(stock_total_kg) AS volume_total_kg,
               SUM(valeur_totale_eur) AS valeur_totale_eur
        FROM ALPINE_ICED.FLAVORS_CONSUMPTION.DT_ROTATION_STOCK
        GROUP BY statut_rotation
        ORDER BY valeur_totale_eur DESC
    """).to_pandas()

    col1, col2 = st.columns(2)
    with col1:
        st.bar_chart(stock_data.set_index("STATUT_ROTATION")["NB_INGREDIENTS"])
    with col2:
        st.bar_chart(stock_data.set_index("STATUT_ROTATION")["VALEUR_TOTALE_EUR"])

    st.divider()
    st.subheader("Ingredients en rupture imminente")
    rupture = session.sql("""
        SELECT nom_ingredient, famille, entrepot, stock_total_kg,
               couverture_mois, jours_peremption_min, valeur_totale_eur
        FROM ALPINE_ICED.FLAVORS_CONSUMPTION.DT_ROTATION_STOCK
        WHERE statut_rotation = 'RUPTURE_IMMINENTE'
        ORDER BY couverture_mois ASC
    """).to_pandas()
    st.dataframe(rupture, use_container_width=True, hide_index=True)

    st.subheader("Lots proches de la peremption")
    peremption = session.sql("""
        SELECT ingredient_id, nom_ingredient, entrepot, lot, stock_kg,
               jours_avant_peremption, valeur_stock_eur
        FROM ALPINE_ICED.FLAVORS_INTEGRATION.FACT_INVENTAIRE
        WHERE statut_peremption IN ('CRITIQUE', 'PERIME')
        ORDER BY jours_avant_peremption ASC
        LIMIT 20
    """).to_pandas()
    st.dataframe(peremption, use_container_width=True, hide_index=True)

# =============================================================================
# Tab 4: Performance Fournisseurs
# =============================================================================
with tab4:
    st.subheader("Performance des Fournisseurs")
    fournisseurs = session.sql("""
        SELECT nom, pays, categorie, delai_moyen_jours, note_fiabilite,
               niveau_risque, nb_ingredients_fournis
        FROM ALPINE_ICED.FLAVORS_INTEGRATION.DIM_FOURNISSEUR
        WHERE est_actif = TRUE
        ORDER BY note_fiabilite ASC
    """).to_pandas()

    col1, col2 = st.columns(2)
    with col1:
        st.metric("Fournisseurs actifs", len(fournisseurs))
        critiques = fournisseurs[fournisseurs["NIVEAU_RISQUE"].isin(["CRITIQUE", "ELEVE"])]
        st.metric("Fournisseurs a risque", len(critiques))

    with col2:
        st.bar_chart(
            fournisseurs.set_index("NOM")["NOTE_FIABILITE"].sort_values(),
            use_container_width=True
        )

    st.dataframe(fournisseurs, use_container_width=True, hide_index=True)

# =============================================================================
# Tab 5: Pipeline R&D
# =============================================================================
with tab5:
    st.subheader("Pipeline Formulations")
    formulations = session.sql("""
        SELECT formulation_id, nom, type_produit, client_cible, statut,
               nb_ingredients, nb_ingredients_volatils,
               dernier_score_sensoriel, derniere_conformite
        FROM ALPINE_ICED.FLAVORS_INTEGRATION.DIM_FORMULATION
        ORDER BY
            CASE statut WHEN 'EN_TEST' THEN 1 WHEN 'ACTIVE' THEN 2 ELSE 3 END,
            dernier_score_sensoriel DESC NULLS LAST
    """).to_pandas()

    col1, col2, col3 = st.columns(3)
    col1.metric("Actives", len(formulations[formulations["STATUT"] == "ACTIVE"]))
    col2.metric("En test", len(formulations[formulations["STATUT"] == "EN_TEST"]))
    col3.metric("Archivees", len(formulations[formulations["STATUT"] == "ARCHIVE"]))

    statut_filter = st.selectbox("Filtrer par statut", ["Tous", "ACTIVE", "EN_TEST", "ARCHIVE"])
    if statut_filter != "Tous":
        formulations = formulations[formulations["STATUT"] == statut_filter]

    st.dataframe(formulations, use_container_width=True, hide_index=True)

    st.divider()
    st.subheader("Derniers resultats de laboratoire")
    lab = session.sql("""
        SELECT r.cd_form, f.nom_formule, r.type_test, r.dt_test,
               r.score_sensoriel, r.conformite_regl, r.notes_degustation
        FROM ALPINE_ICED.RAW_MARIADB.RESULTAT_LABO r
        JOIN ALPINE_ICED.RAW_MARIADB.FORMULE f ON r.cd_form = f.cd_form
        WHERE r.validee = TRUE
        ORDER BY r.dt_test DESC
        LIMIT 15
    """).to_pandas()
    st.dataframe(lab, use_container_width=True, hide_index=True)
