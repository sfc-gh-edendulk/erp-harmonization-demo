SELECT
    id_ordre AS production_id,
    code_formule AS formulation_id,
    date_debut,
    date_fin,
    quantite_kg,
    machine_id,
    ligne_production,
    operateur,
    statut,
    rendement_pct,
    lot_sortie,
    DATEDIFF('hour', date_debut, date_fin) AS duree_heures
FROM {{ source('sqlserver', 'ORDRE_PRODUCTION') }}
