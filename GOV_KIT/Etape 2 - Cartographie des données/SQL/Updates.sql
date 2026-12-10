-- A. Enregistrer la validation d'un Data Owner après le comité C01
UPDATE prod_governance.registry.ref_data_owners
SET validation_status = 'VALIDE',
    validation_date   = DATE '2026-12-12',
    updated_by        = current_user(),
    updated_at        = current_timestamp()
WHERE owner_rule_id = 'OWN-01';

-- B. Passer une anomalie en cours ou close après remédiation
UPDATE prod_governance.registry.ref_anomalies_registre
SET status        = 'CLOS',
    analyst_notes = CONCAT(COALESCE(analyst_notes, ''), ' | Privilège SELECT account users révoqué le 2026-12-11.'),
    updated_by    = current_user(),
    updated_at    = current_timestamp()
WHERE anomaly_id = 'ANO-01';

-- C. Mettre à jour l'avancement d'une action du plan de recommandations
UPDATE prod_governance.registry.ref_plan_actions
SET status     = 'TERMINE',
    updated_by = current_user(),
    updated_at = current_timestamp()
WHERE action_id = 'ACT-01';

-- D. Consulter l'historique des modifications d'une table de référence (Delta Time Travel)
DESCRIBE HISTORY prod_governance.registry.ref_data_owners;
