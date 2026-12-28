
-- Exemple d'enregistrement des validations après le comité C01
-- 1. Enregistrer la validation d'un Data Owner dans ref_data_owners
UPDATE prod_governance.registry.ref_data_owners
SET validation_status = 'VALIDE',
    validation_date   = DATE '2026-12-28',
    updated_by        = current_user(),
    updated_at        = current_timestamp()
WHERE owner_rule_id = 'OWN-01'; -- Adapter selon OWN-01..OWN-04

-- 2. Consigner un arbitrage ou une réserve dans ref_anomalies_registre
UPDATE prod_governance.registry.ref_anomalies_registre
SET analyst_notes = CONCAT(COALESCE(analyst_notes, ''), ' | Validé comité C01 le 28/12/2026 par M. Moreau.'),
    updated_by    = current_user(),
    updated_at    = current_timestamp()
WHERE anomaly_id = 'ANO-06';

-- Vérification de la synthèse consolidée
SELECT *
FROM prod_governance.registry.v_synthese_domaine_c01
ORDER BY catalogue_uc;
