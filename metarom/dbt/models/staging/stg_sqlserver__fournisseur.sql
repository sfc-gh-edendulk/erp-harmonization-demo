SELECT
    code_fournisseur AS supplier_id,
    raison_sociale AS nom,
    pays,
    ville,
    region,
    delai_livraison_j AS delai_moyen_jours,
    note_fiabilite,
    categorie,
    contact_nom,
    contact_email,
    actif AS est_actif,
    date_creation
FROM {{ source('sqlserver', 'FOURNISSEUR') }}
