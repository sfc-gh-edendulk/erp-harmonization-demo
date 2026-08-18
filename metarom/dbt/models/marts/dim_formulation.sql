WITH formules AS (
    SELECT * FROM {{ ref('stg_mariadb__formule') }}
),

composition_stats AS (
    SELECT
        c.formulation_id,
        COUNT(*) AS nb_ingredients,
        SUM(CASE WHEN c.est_substituable THEN 1 ELSE 0 END) AS nb_substituables,
        SUM(CASE WHEN i.famille IN ('VANILLE', 'FRUIT', 'AGRUME', 'EPICE') THEN 1 ELSE 0 END) AS nb_ingredients_volatils
    FROM {{ ref('stg_mariadb__composition') }} c
    LEFT JOIN {{ ref('stg_sqlserver__ingredient') }} i ON c.ingredient_id = i.ingredient_id
    GROUP BY c.formulation_id
),

latest_lab AS (
    SELECT
        cd_form AS formulation_id,
        score_sensoriel AS dernier_score_sensoriel,
        conformite_regl AS derniere_conformite
    FROM {{ source('mariadb', 'RESULTAT_LABO') }}
    WHERE validee = TRUE
    QUALIFY ROW_NUMBER() OVER (PARTITION BY cd_form ORDER BY dt_test DESC) = 1
)

SELECT
    f.formulation_id,
    f.nom,
    f.type_produit,
    f.sous_type,
    f.version,
    f.date_creation,
    f.date_modification,
    f.statut,
    f.client_cible,
    f.responsable_rd,
    f.score_innovation,
    COALESCE(cs.nb_ingredients, 0) AS nb_ingredients,
    COALESCE(cs.nb_substituables, 0) AS nb_ingredients_substituables,
    COALESCE(cs.nb_ingredients_volatils, 0) AS nb_ingredients_volatils,
    lab.dernier_score_sensoriel,
    lab.derniere_conformite
FROM formules f
LEFT JOIN composition_stats cs ON f.formulation_id = cs.formulation_id
LEFT JOIN latest_lab lab ON f.formulation_id = lab.formulation_id
