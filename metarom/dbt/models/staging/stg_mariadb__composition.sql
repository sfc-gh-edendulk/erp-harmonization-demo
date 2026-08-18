SELECT
    cd_form AS formulation_id,
    cd_ing AS ingredient_id,
    pct_min,
    pct_max,
    pct_nominal,
    role_fonctionnel,
    substituable AS est_substituable,
    groupe_substitution,
    ordre_ajout
FROM {{ source('mariadb', 'COMPOSITION') }}
