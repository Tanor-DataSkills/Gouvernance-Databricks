-- Exemple d'enregistrement des validations après le comité C01
UPDATE prod_governance.registry.ref_data_owners
SET validation_status = 'VALIDE_AVEC_RESERVES',
    validation_date   = current_date(),
    updated_by        = current_user(),
    updated_at        = current_timestamp()
WHERE owner_rule_id IN ('OWN-01', 'OWN-02', 'OWN-03', 'OWN-04');

-- Vérification de la synthèse consolidée
SELECT *
FROM prod_governance.registry.v_synthese_domaine_c01
ORDER BY catalogue_uc;
```[cite: 1, 4]
