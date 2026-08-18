WITH ingredients AS (
    SELECT * FROM {{ ref('dim_ingredient') }}
),

fournisseurs AS (
    SELECT * FROM {{ ref('dim_fournisseur') }}
),

latest_price AS (
    SELECT ingredient_id, prix_marche_eur_kg, indice_volatilite
    FROM {{ ref('stg_mariadb__prix_marche') }}
    QUALIFY ROW_NUMBER() OVER (PARTITION BY ingredient_id ORDER BY mois DESC) = 1
),

prev_price AS (
    SELECT ingredient_id, prix_marche_eur_kg
    FROM {{ ref('stg_mariadb__prix_marche') }}
    WHERE mois <= DATEADD('month', -3, CURRENT_DATE())
    QUALIFY ROW_NUMBER() OVER (PARTITION BY ingredient_id ORDER BY mois DESC) = 1
),

stock_agg AS (
    SELECT ingredient_id, SUM(stock_kg) AS stock_total_kg
    FROM {{ ref('stg_sqlserver__inventaire') }}
    WHERE jours_avant_peremption > 0
    GROUP BY ingredient_id
)

SELECT
    i.ingredient_id,
    i.nom AS ingredient_nom,
    i.famille,
    i.origine,
    i.supplier_id,
    f.nom AS fournisseur_nom,
    f.pays AS fournisseur_pays,
    f.delai_moyen_jours,
    f.note_fiabilite,
    f.niveau_risque AS risque_fournisseur,
    lp.prix_marche_eur_kg AS prix_actuel,
    pp.prix_marche_eur_kg AS prix_3_mois,
    CASE
        WHEN pp.prix_marche_eur_kg > 0
        THEN ROUND((lp.prix_marche_eur_kg - pp.prix_marche_eur_kg) / pp.prix_marche_eur_kg * 100, 1)
        ELSE 0
    END AS variation_prix_3m_pct,
    COALESCE(lp.indice_volatilite, 0) AS indice_volatilite,
    sa.stock_total_kg,
    i.nb_formulations_actives,
    -- Risk score (0-100)
    LEAST(100, GREATEST(0,
        (CASE WHEN f.note_fiabilite < 7 THEN 30 WHEN f.note_fiabilite < 8 THEN 15 ELSE 0 END)
        + (CASE WHEN f.delai_moyen_jours > 30 THEN 20 WHEN f.delai_moyen_jours > 15 THEN 10 ELSE 0 END)
        + (CASE WHEN COALESCE(lp.indice_volatilite, 0) > 7 THEN 25
                WHEN COALESCE(lp.indice_volatilite, 0) > 4 THEN 12 ELSE 0 END)
        + (CASE WHEN i.nb_formulations_actives > 10 THEN 15
                WHEN i.nb_formulations_actives > 5 THEN 8 ELSE 0 END)
    )) AS score_risque
FROM ingredients i
LEFT JOIN fournisseurs f ON i.supplier_id = f.supplier_id
LEFT JOIN latest_price lp ON i.ingredient_id = lp.ingredient_id
LEFT JOIN prev_price pp ON i.ingredient_id = pp.ingredient_id
LEFT JOIN stock_agg sa ON i.ingredient_id = sa.ingredient_id
WHERE i.est_actif = TRUE
