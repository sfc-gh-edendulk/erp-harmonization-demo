SELECT
    cd_form AS formulation_id,
    nom_formule AS nom,
    type_prod AS type_produit,
    sous_type,
    version,
    dt_creation AS date_creation,
    dt_modification AS date_modification,
    statut,
    client_cible,
    responsable_rd,
    score_innovation,
    notes
FROM {{ source('mariadb', 'FORMULE') }}
