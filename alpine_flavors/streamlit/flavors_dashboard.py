import streamlit as st
import pandas as pd
import altair as alt
from snowflake.snowpark.context import get_active_session

st.set_page_config(page_title="Alpine Flavors", layout="wide", page_icon="🍮")

session = get_active_session()

# --- Snowflake-ish palette ---
BLEU = "#29B5E8"
BLEU_FONCE = "#11567F"
ROUGE = "#E5484D"
ORANGE = "#F5A623"
VERT = "#30A46C"
GRIS = "#8B949E"

st.markdown("""
<style>
  .block-container {padding-top: 2rem;}
  [data-testid="stMetricValue"] {font-size: 1.9rem;}
  h1 {font-size: 2rem !important;}
</style>
""", unsafe_allow_html=True)


@st.cache_data(ttl=300)
def q(sql: str) -> pd.DataFrame:
    return session.sql(sql).to_pandas()


st.title("Alpine Flavors — Pilotage Opérations")
st.caption(
    "Division Arômes & Caramels · données consolidées depuis SQL Server, MariaDB et l'ERP JSON"
)

tab1, tab2, tab3, tab4, tab5 = st.tabs([
    "Vue d'ensemble",
    "Risque Supply Chain",
    "Rotation des Stocks",
    "Fournisseurs",
    "Pipeline R&D",
])

# =============================================================================
# Tab 1 — Vue d'ensemble
# =============================================================================
with tab1:
    kpi = q("SELECT * FROM ALPINE_ICED.FLAVORS_CONSUMPTION.DT_KPI_OVERVIEW")

    if not kpi.empty:
        r = kpi.iloc[0]
        c1, c2, c3, c4, c5 = st.columns(5)
        c1.metric("Formulations actives", int(r["FORMULATIONS_ACTIVES"]))
        c2.metric("Ingrédients à risque", int(r["INGREDIENTS_A_RISQUE"]),
                  help="Score de risque supérieur à 50 sur 100")
        c3.metric("Score risque moyen", f"{r['SCORE_RISQUE_MOYEN']:.0f}/100")
        c4.metric("CA 12 mois", f"{r['CA_12_MOIS_EUR']:,.0f} €".replace(",", " "))
        c5.metric("Rendement production", f"{r['RENDEMENT_MOYEN_3M']:.1f} %")

    st.divider()

    col_g, col_d = st.columns([3, 2])

    with col_g:
        st.subheader("Chiffre d'affaires exposé au risque supply chain")
        expo = q("""
            SELECT formulation_nom, client_cible, niveau_risque_global,
                   risque_max_ingredient, ca_12_mois_eur
            FROM ALPINE_ICED.FLAVORS_CONSUMPTION.DT_FORMULATION_RISQUE
            WHERE ca_12_mois_eur > 0
            ORDER BY ca_12_mois_eur DESC
        """)
        if not expo.empty:
            chart = alt.Chart(expo).mark_bar(cornerRadiusEnd=3).encode(
                x=alt.X("CA_12_MOIS_EUR:Q", title="CA 12 mois (€)"),
                y=alt.Y("FORMULATION_NOM:N", sort="-x", title=None),
                color=alt.Color(
                    "NIVEAU_RISQUE_GLOBAL:N",
                    title="Niveau de risque",
                    scale=alt.Scale(
                        domain=["CRITIQUE", "ELEVE", "MOYEN", "FAIBLE"],
                        range=[ROUGE, ORANGE, BLEU, VERT],
                    ),
                ),
                tooltip=["FORMULATION_NOM", "CLIENT_CIBLE", "NIVEAU_RISQUE_GLOBAL",
                         alt.Tooltip("CA_12_MOIS_EUR:Q", format=",.0f", title="CA (€)"),
                         alt.Tooltip("RISQUE_MAX_INGREDIENT:Q", title="Score risque")],
            ).properties(height=340)
            st.altair_chart(chart, use_container_width=True)

    with col_d:
        st.subheader("Répartition du risque")
        rep = q("""
            SELECT niveau_risque_global, COUNT(*) AS nb,
                   SUM(ca_12_mois_eur) AS ca
            FROM ALPINE_ICED.FLAVORS_CONSUMPTION.DT_FORMULATION_RISQUE
            GROUP BY niveau_risque_global
        """)
        if not rep.empty:
            donut = alt.Chart(rep).mark_arc(innerRadius=55).encode(
                theta=alt.Theta("NB:Q"),
                color=alt.Color(
                    "NIVEAU_RISQUE_GLOBAL:N",
                    title="Niveau",
                    scale=alt.Scale(
                        domain=["CRITIQUE", "ELEVE", "MOYEN", "FAIBLE"],
                        range=[ROUGE, ORANGE, BLEU, VERT],
                    ),
                ),
                tooltip=["NIVEAU_RISQUE_GLOBAL",
                         alt.Tooltip("NB:Q", title="Formulations"),
                         alt.Tooltip("CA:Q", format=",.0f", title="CA (€)")],
            ).properties(height=340)
            st.altair_chart(donut, use_container_width=True)

    st.subheader("Formulations les plus exposées")
    crit = q("""
        SELECT formulation_nom AS "Formulation",
               client_cible AS "Client",
               niveau_risque_global AS "Risque",
               risque_max_ingredient AS "Score",
               ROUND(ca_12_mois_eur) AS "CA 12 mois (EUR)",
               ingredients_a_risque AS "Ingrédients menacés"
        FROM ALPINE_ICED.FLAVORS_CONSUMPTION.DT_FORMULATION_RISQUE
        WHERE niveau_risque_global IN ('CRITIQUE', 'ELEVE')
        ORDER BY ca_12_mois_eur DESC
    """)
    st.dataframe(crit, use_container_width=True, hide_index=True)

# =============================================================================
# Tab 2 — Risque Supply Chain
# =============================================================================
with tab2:
    risk = q("""
        SELECT ingredient_nom, famille, origine, fournisseur_nom, fournisseur_pays,
               score_risque, variation_prix_3m_pct, indice_volatilite,
               delai_moyen_jours, note_fiabilite, nb_formulations_actives,
               COALESCE(stock_total_kg, 0) AS stock_total_kg
        FROM ALPINE_ICED.FLAVORS_CONSUMPTION.DT_RISQUE_SUPPLY_CHAIN
        ORDER BY score_risque DESC
    """)

    c1, c2 = st.columns([1, 3])
    with c1:
        seuil = st.slider("Score de risque minimum", 0, 100, 10, step=5)
        familles = st.multiselect(
            "Familles",
            options=sorted(risk["FAMILLE"].dropna().unique()),
            default=[],
        )

    vue = risk[risk["SCORE_RISQUE"] >= seuil]
    if familles:
        vue = vue[vue["FAMILLE"].isin(familles)]

    with c2:
        st.subheader("Exposition : score de risque vs nombre de formulations")
        if not vue.empty:
            scatter = alt.Chart(vue).mark_circle(opacity=0.8, stroke="white", strokeWidth=1).encode(
                x=alt.X("SCORE_RISQUE:Q", title="Score de risque (0-100)",
                        scale=alt.Scale(domain=[0, 100])),
                y=alt.Y("NB_FORMULATIONS_ACTIVES:Q", title="Formulations actives concernées"),
                size=alt.Size("INDICE_VOLATILITE:Q", title="Volatilité prix",
                              scale=alt.Scale(range=[80, 900])),
                color=alt.Color("FAMILLE:N", title="Famille"),
                tooltip=["INGREDIENT_NOM", "FAMILLE", "FOURNISSEUR_NOM", "FOURNISSEUR_PAYS",
                         alt.Tooltip("SCORE_RISQUE:Q", title="Score"),
                         alt.Tooltip("DELAI_MOYEN_JOURS:Q", title="Délai (j)"),
                         alt.Tooltip("NOTE_FIABILITE:Q", title="Fiabilité /10"),
                         alt.Tooltip("NB_FORMULATIONS_ACTIVES:Q", title="Formulations")],
            ).properties(height=360)
            st.altair_chart(scatter, use_container_width=True)
            st.caption(
                "Coin supérieur droit = danger : ingrédient risqué utilisé dans beaucoup "
                "de formulations. La taille du point reflète la volatilité du prix marché."
            )

    st.divider()
    ca, cb = st.columns(2)

    with ca:
        st.subheader("Top 12 par score de risque")
        top = vue.head(12)
        if not top.empty:
            bars = alt.Chart(top).mark_bar(cornerRadiusEnd=3).encode(
                x=alt.X("SCORE_RISQUE:Q", title="Score de risque"),
                y=alt.Y("INGREDIENT_NOM:N", sort="-x", title=None),
                color=alt.Color("SCORE_RISQUE:Q", legend=None,
                                scale=alt.Scale(scheme="orangered")),
                tooltip=["INGREDIENT_NOM", "FOURNISSEUR_NOM", "SCORE_RISQUE"],
            ).properties(height=340)
            st.altair_chart(bars, use_container_width=True)

    with cb:
        st.subheader("Saisonnalité des prix marché")
        prix = q("""
            SELECT p.mois, i.libelle AS ingredient, p.prix_marche_eur_kg
            FROM ALPINE_ICED.RAW_MARIADB.PRIX_MARCHE p
            JOIN ALPINE_ICED.RAW_SQLSERVER.INGREDIENT i
              ON p.cd_ing = i.code_ingredient
            ORDER BY p.mois
        """)
        if not prix.empty:
            choix = st.multiselect(
                "Ingrédients",
                options=sorted(prix["INGREDIENT"].unique()),
                default=sorted(prix["INGREDIENT"].unique())[:2],
                label_visibility="collapsed",
            )
            sel = prix[prix["INGREDIENT"].isin(choix)] if choix else prix
            if not sel.empty:
                line = alt.Chart(sel).mark_line(point=True, strokeWidth=2).encode(
                    x=alt.X("MOIS:T", title=None),
                    y=alt.Y("PRIX_MARCHE_EUR_KG:Q", title="Prix (€/kg)",
                            scale=alt.Scale(zero=False)),
                    color=alt.Color("INGREDIENT:N", title=None,
                                    legend=alt.Legend(orient="bottom")),
                    tooltip=["INGREDIENT", alt.Tooltip("MOIS:T", format="%b %Y"),
                             alt.Tooltip("PRIX_MARCHE_EUR_KG:Q", format=".2f", title="€/kg")],
                ).properties(height=300)
                st.altair_chart(line, use_container_width=True)

    st.subheader("Détail des matières premières")
    st.dataframe(
        vue.rename(columns={
            "INGREDIENT_NOM": "Ingrédient", "FAMILLE": "Famille", "ORIGINE": "Origine",
            "FOURNISSEUR_NOM": "Fournisseur", "FOURNISSEUR_PAYS": "Pays",
            "SCORE_RISQUE": "Score", "VARIATION_PRIX_3M_PCT": "Var. prix 3m (%)",
            "INDICE_VOLATILITE": "Volatilité", "DELAI_MOYEN_JOURS": "Délai (j)",
            "NOTE_FIABILITE": "Fiabilité", "NB_FORMULATIONS_ACTIVES": "Formulations",
            "STOCK_TOTAL_KG": "Stock (kg)",
        }),
        use_container_width=True, hide_index=True,
    )

# =============================================================================
# Tab 3 — Rotation des Stocks
# =============================================================================
with tab3:
    rot = q("""
        SELECT statut_rotation, COUNT(*) AS nb_ingredients,
               SUM(stock_total_kg) AS volume_kg,
               SUM(valeur_totale_eur) AS valeur_eur
        FROM ALPINE_ICED.FLAVORS_CONSUMPTION.DT_ROTATION_STOCK
        GROUP BY statut_rotation
        ORDER BY valeur_eur DESC
    """)

    if not rot.empty:
        total_val = rot["VALEUR_EUR"].sum()
        c1, c2, c3 = st.columns(3)
        c1.metric("Valeur du stock", f"{total_val:,.0f} €".replace(",", " "))
        rupt = rot[rot["STATUT_ROTATION"] == "RUPTURE_IMMINENTE"]["NB_INGREDIENTS"].sum()
        sur = rot[rot["STATUT_ROTATION"] == "SURSTOCK"]["NB_INGREDIENTS"].sum()
        c2.metric("Rupture imminente", int(rupt))
        c3.metric("Surstock", int(sur))

        st.divider()
        ca, cb = st.columns(2)
        with ca:
            st.subheader("Valeur du stock par statut de rotation")
            b = alt.Chart(rot).mark_bar(cornerRadiusEnd=3).encode(
                x=alt.X("VALEUR_EUR:Q", title="Valeur (€)"),
                y=alt.Y("STATUT_ROTATION:N", sort="-x", title=None),
                color=alt.Color("STATUT_ROTATION:N", legend=None,
                                scale=alt.Scale(
                                    domain=["RUPTURE_IMMINENTE", "STOCK_BAS", "NORMAL",
                                            "SURSTOCK", "DORMANT"],
                                    range=[ROUGE, ORANGE, VERT, BLEU, GRIS])),
                tooltip=["STATUT_ROTATION",
                         alt.Tooltip("NB_INGREDIENTS:Q", title="Ingrédients"),
                         alt.Tooltip("VALEUR_EUR:Q", format=",.0f", title="Valeur (€)")],
            ).properties(height=280)
            st.altair_chart(b, use_container_width=True)

        with cb:
            st.subheader("Lots proches de la péremption")
            per = q("""
                SELECT nom_ingredient, entrepot, lot, stock_kg,
                       jours_avant_peremption, valeur_stock_eur, statut_peremption
                FROM ALPINE_ICED.FLAVORS_INTEGRATION.FACT_INVENTAIRE
                ORDER BY jours_avant_peremption ASC
                LIMIT 15
            """)
            if not per.empty:
                pb = alt.Chart(per).mark_bar(cornerRadiusEnd=3).encode(
                    x=alt.X("JOURS_AVANT_PEREMPTION:Q", title="Jours avant péremption"),
                    y=alt.Y("NOM_INGREDIENT:N", sort="x", title=None),
                    color=alt.Color("STATUT_PEREMPTION:N", title="Statut",
                                    scale=alt.Scale(
                                        domain=["PERIME", "CRITIQUE", "ATTENTION", "OK"],
                                        range=[ROUGE, ORANGE, "#F7CE45", VERT]),
                                    legend=alt.Legend(orient="bottom")),
                    tooltip=["NOM_INGREDIENT", "ENTREPOT", "LOT",
                             alt.Tooltip("STOCK_KG:Q", title="Stock (kg)"),
                             alt.Tooltip("JOURS_AVANT_PEREMPTION:Q", title="Jours"),
                             alt.Tooltip("VALEUR_STOCK_EUR:Q", format=",.0f", title="Valeur (€)")],
                ).properties(height=280)
                st.altair_chart(pb, use_container_width=True)

    st.subheader("État détaillé des stocks")
    detail = q("""
        SELECT nom_ingredient AS "Ingrédient", famille AS "Famille",
               statut_rotation AS "Rotation",
               ROUND(stock_total_kg, 1) AS "Stock (kg)",
               ROUND(conso_moyenne_mois_kg, 1) AS "Conso/mois (kg)",
               couverture_mois AS "Couverture (mois)",
               ROUND(valeur_totale_eur) AS "Valeur (EUR)",
               nb_lots AS "Lots",
               entrepots AS "Entrepôts",
               jours_peremption_min AS "Péremption min (j)"
        FROM ALPINE_ICED.FLAVORS_CONSUMPTION.DT_ROTATION_STOCK
        ORDER BY couverture_mois ASC NULLS LAST
    """)
    st.dataframe(detail, use_container_width=True, hide_index=True)

# =============================================================================
# Tab 4 — Fournisseurs
# =============================================================================
with tab4:
    frn = q("""
        SELECT nom, pays, region, categorie, delai_moyen_jours,
               note_fiabilite, niveau_risque, nb_ingredients_fournis
        FROM ALPINE_ICED.FLAVORS_INTEGRATION.DIM_FOURNISSEUR
        WHERE est_actif = TRUE
        ORDER BY note_fiabilite ASC
    """)

    if not frn.empty:
        c1, c2, c3 = st.columns(3)
        c1.metric("Fournisseurs actifs", len(frn))
        c2.metric("À risque élevé ou critique",
                  int((frn["NIVEAU_RISQUE"].isin(["CRITIQUE", "ELEVE"])).sum()))
        c3.metric("Délai moyen", f"{frn['DELAI_MOYEN_JOURS'].mean():.0f} j")

        st.divider()
        st.subheader("Cartographie fiabilité / délai de livraison")
        sc = alt.Chart(frn).mark_circle(opacity=0.85, stroke="white", strokeWidth=1).encode(
            x=alt.X("DELAI_MOYEN_JOURS:Q", title="Délai de livraison (jours)"),
            y=alt.Y("NOTE_FIABILITE:Q", title="Note de fiabilité (/10)",
                    scale=alt.Scale(domain=[4, 10])),
            size=alt.Size("NB_INGREDIENTS_FOURNIS:Q", title="Nb ingrédients",
                          scale=alt.Scale(range=[100, 800])),
            color=alt.Color("NIVEAU_RISQUE:N", title="Risque",
                            scale=alt.Scale(
                                domain=["CRITIQUE", "ELEVE", "MOYEN", "FAIBLE"],
                                range=[ROUGE, ORANGE, BLEU, VERT])),
            tooltip=["NOM", "PAYS", "CATEGORIE",
                     alt.Tooltip("DELAI_MOYEN_JOURS:Q", title="Délai (j)"),
                     alt.Tooltip("NOTE_FIABILITE:Q", title="Fiabilité"),
                     alt.Tooltip("NB_INGREDIENTS_FOURNIS:Q", title="Ingrédients")],
        ).properties(height=400)
        st.altair_chart(sc, use_container_width=True)
        st.caption(
            "Bas-droite = zone de vigilance : fournisseur peu fiable et lointain. "
            "Un gros point signifie une forte dépendance."
        )

        st.dataframe(
            frn.rename(columns={
                "NOM": "Fournisseur", "PAYS": "Pays", "REGION": "Région",
                "CATEGORIE": "Catégorie", "DELAI_MOYEN_JOURS": "Délai (j)",
                "NOTE_FIABILITE": "Fiabilité /10", "NIVEAU_RISQUE": "Risque",
                "NB_INGREDIENTS_FOURNIS": "Nb ingrédients",
            }),
            use_container_width=True, hide_index=True,
        )

# =============================================================================
# Tab 5 — Pipeline R&D
# =============================================================================
with tab5:
    form = q("""
        SELECT formulation_id, nom, type_produit, sous_type, client_cible, statut,
               responsable_rd, nb_ingredients, nb_ingredients_volatils,
               score_innovation, dernier_score_sensoriel
        FROM ALPINE_ICED.FLAVORS_INTEGRATION.DIM_FORMULATION
        ORDER BY score_innovation DESC NULLS LAST
    """)

    if not form.empty:
        c1, c2, c3, c4 = st.columns(4)
        c1.metric("Actives", int((form["STATUT"] == "ACTIVE").sum()))
        c2.metric("En test", int((form["STATUT"] == "EN_TEST").sum()))
        c3.metric("Score innovation moyen", f"{form['SCORE_INNOVATION'].mean():.1f}/10")
        sens = form["DERNIER_SCORE_SENSORIEL"].dropna()
        c4.metric("Score sensoriel moyen", f"{sens.mean():.1f}/10" if len(sens) else "n/a")

        st.divider()
        ca, cb = st.columns([3, 2])

        with ca:
            st.subheader("Innovation vs performance sensorielle")
            noted = form.dropna(subset=["DERNIER_SCORE_SENSORIEL"])
            if not noted.empty:
                s = alt.Chart(noted).mark_circle(size=220, opacity=0.85,
                                                 stroke="white", strokeWidth=1).encode(
                    x=alt.X("SCORE_INNOVATION:Q", title="Score innovation",
                            scale=alt.Scale(domain=[5, 10])),
                    y=alt.Y("DERNIER_SCORE_SENSORIEL:Q", title="Dernier score sensoriel",
                            scale=alt.Scale(domain=[7, 10])),
                    color=alt.Color("TYPE_PRODUIT:N", title="Type"),
                    tooltip=["NOM", "TYPE_PRODUIT", "CLIENT_CIBLE", "RESPONSABLE_RD",
                             alt.Tooltip("SCORE_INNOVATION:Q", title="Innovation"),
                             alt.Tooltip("DERNIER_SCORE_SENSORIEL:Q", title="Sensoriel")],
                ).properties(height=330)
                st.altair_chart(s, use_container_width=True)

        with cb:
            st.subheader("Portefeuille par type")
            par_type = form.groupby("TYPE_PRODUIT").size().reset_index(name="nb")
            d = alt.Chart(par_type).mark_arc(innerRadius=55).encode(
                theta=alt.Theta("nb:Q"),
                color=alt.Color("TYPE_PRODUIT:N", title=None,
                                legend=alt.Legend(orient="bottom")),
                tooltip=["TYPE_PRODUIT", alt.Tooltip("nb:Q", title="Formulations")],
            ).properties(height=330)
            st.altair_chart(d, use_container_width=True)

        filtre = st.selectbox("Filtrer par statut", ["Tous", "ACTIVE", "EN_TEST", "ARCHIVE"])
        vue_f = form if filtre == "Tous" else form[form["STATUT"] == filtre]
        st.dataframe(
            vue_f.rename(columns={
                "FORMULATION_ID": "Code", "NOM": "Formulation",
                "TYPE_PRODUIT": "Type", "SOUS_TYPE": "Sous-type",
                "CLIENT_CIBLE": "Client", "STATUT": "Statut",
                "RESPONSABLE_RD": "Responsable R&D", "NB_INGREDIENTS": "Nb ingrédients",
                "NB_INGREDIENTS_VOLATILS": "Dont volatils",
                "SCORE_INNOVATION": "Innovation", "DERNIER_SCORE_SENSORIEL": "Sensoriel",
            }),
            use_container_width=True, hide_index=True,
        )

        st.subheader("Derniers résultats de laboratoire")
        lab = q("""
            SELECT f.nom_formule AS "Formulation", r.type_test AS "Type de test",
                   r.dt_test AS "Date", r.score_sensoriel AS "Score",
                   r.conformite_regl AS "Conforme", r.technicien AS "Technicien",
                   r.notes_degustation AS "Notes"
            FROM ALPINE_ICED.RAW_MARIADB.RESULTAT_LABO r
            JOIN ALPINE_ICED.RAW_MARIADB.FORMULE f ON r.cd_form = f.cd_form
            WHERE r.validee = TRUE
            ORDER BY r.dt_test DESC
        """)
        st.dataframe(lab, use_container_width=True, hide_index=True)
