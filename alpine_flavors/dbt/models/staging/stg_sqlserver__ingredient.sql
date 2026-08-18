SELECT
    code_ingredient AS ingredient_id,
    libelle AS nom,
    famille,
    sous_famille,
    origine_geo AS origine,
    fournisseur_code AS supplier_id,
    unite_mesure,
    prix_unitaire_eur AS prix_catalogue,
    duree_vie_jours,
    temp_stockage,
    certification,
    allergene AS est_allergene,
    actif AS est_actif,
    date_creation
FROM {{ source('sqlserver', 'INGREDIENT') }}
