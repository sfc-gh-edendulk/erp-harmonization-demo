WITH ingredients AS (
    SELECT * FROM {{ ref('stg_sqlserver__ingredient') }}
),

specs AS (
    SELECT * FROM {{ source('mariadb', 'INGREDIENT_SPEC') }}
),

usage_stats AS (
    SELECT
        c.ingredient_id,
        COUNT(DISTINCT c.formulation_id) AS nb_formulations_actives
    FROM {{ ref('stg_mariadb__composition') }} c
    JOIN {{ ref('stg_mariadb__formule') }} f ON c.formulation_id = f.formulation_id
    WHERE f.statut = 'ACTIVE'
    GROUP BY c.ingredient_id
)

SELECT
    i.ingredient_id,
    i.nom,
    i.famille,
    i.sous_famille,
    i.origine,
    i.supplier_id,
    i.unite_mesure,
    i.prix_catalogue,
    i.duree_vie_jours,
    i.temp_stockage,
    i.certification,
    i.est_allergene,
    i.est_actif,
    s.fam_ing AS famille_rd,
    s.certif AS certification_rd,
    s.allergene AS type_allergene,
    COALESCE(u.nb_formulations_actives, 0) AS nb_formulations_actives
FROM ingredients i
LEFT JOIN specs s ON i.ingredient_id = s.cd_ing
LEFT JOIN usage_stats u ON i.ingredient_id = u.ingredient_id
