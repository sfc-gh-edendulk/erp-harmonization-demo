SELECT
    cd_ing AS ingredient_id,
    mois,
    prix_marche_eur_kg,
    variation_pct,
    indice_volatilite,
    source_donnee
FROM {{ source('mariadb', 'PRIX_MARCHE') }}
