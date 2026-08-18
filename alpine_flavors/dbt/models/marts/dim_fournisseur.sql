WITH fournisseurs AS (
    SELECT * FROM {{ ref('stg_sqlserver__fournisseur') }}
),

ingredient_counts AS (
    SELECT supplier_id, COUNT(*) AS nb_ingredients_fournis
    FROM {{ ref('stg_sqlserver__ingredient') }}
    WHERE est_actif = TRUE
    GROUP BY supplier_id
)

SELECT
    f.supplier_id,
    f.nom,
    f.pays,
    f.ville,
    f.region,
    f.delai_moyen_jours,
    f.note_fiabilite,
    f.categorie,
    f.contact_nom,
    f.contact_email,
    f.est_actif,
    COALESCE(ic.nb_ingredients_fournis, 0) AS nb_ingredients_fournis,
    CASE
        WHEN f.note_fiabilite < 6.0 THEN 'CRITIQUE'
        WHEN f.note_fiabilite < 7.5 OR f.delai_moyen_jours > 30 THEN 'ELEVE'
        WHEN f.note_fiabilite < 8.5 OR f.delai_moyen_jours > 15 THEN 'MOYEN'
        ELSE 'FAIBLE'
    END AS niveau_risque
FROM fournisseurs f
LEFT JOIN ingredient_counts ic ON f.supplier_id = ic.supplier_id
