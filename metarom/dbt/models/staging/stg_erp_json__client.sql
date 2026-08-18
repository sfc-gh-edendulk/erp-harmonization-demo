SELECT
    raw_json:clientId::STRING AS client_id,
    raw_json:raisonSociale::STRING AS raison_sociale,
    raw_json:pays::STRING AS pays,
    raw_json:ville::STRING AS ville,
    raw_json:segment::STRING AS segment,
    raw_json:contactPrincipal.nom::STRING AS contact_nom,
    raw_json:contactPrincipal.prenom::STRING AS contact_prenom,
    raw_json:contactPrincipal.email::STRING AS contact_email,
    raw_json:ca_annuel_eur::NUMBER(18,2) AS ca_annuel_eur,
    raw_json:actif::BOOLEAN AS est_actif
FROM {{ source('erp_json', 'CLIENT') }}
