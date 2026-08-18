SELECT
    code_ingredient AS ingredient_id,
    entrepot,
    lot,
    quantite_disponible AS stock_kg,
    date_peremption,
    date_derniere_maj,
    zone_stockage,
    DATEDIFF('day', CURRENT_DATE(), date_peremption) AS jours_avant_peremption
FROM {{ source('sqlserver', 'INVENTAIRE') }}
