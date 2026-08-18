SELECT
    cmd.raw_json:commandeId::STRING AS commande_id,
    cmd.raw_json:clientId::STRING AS client_id,
    cmd.raw_json:dateCommande::DATE AS date_commande,
    cmd.raw_json:dateLivraisonSouhaitee::DATE AS date_livraison_souhaitee,
    cmd.raw_json:statut::STRING AS statut,
    cmd.raw_json:commercial::STRING AS commercial,
    cmd.raw_json:montantTotalEur::NUMBER(18,2) AS montant_total_eur,
    line.value:formuleRef::STRING AS formulation_id,
    line.value:quantiteKg::NUMBER(18,2) AS quantite_kg,
    line.value:prixUnitaireEur::NUMBER(18,2) AS prix_unitaire_eur,
    (line.value:quantiteKg::NUMBER * line.value:prixUnitaireEur::NUMBER)::NUMBER(18,2) AS montant_ligne_eur
FROM {{ source('erp_json', 'COMMANDE_CLIENT') }} cmd,
    LATERAL FLATTEN(input => cmd.raw_json:lignes) line
