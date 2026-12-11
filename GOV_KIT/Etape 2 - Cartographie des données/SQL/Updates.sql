
/*======================================================================================================================================================================================================
                                                           UPDATE status après reunions
Après chaque point - Mise à jour des status de validation - des status des anomalies - des status des actions faites

Les tables de référence (ref_workspaces, ref_data_owners, ref_anomalies_registre, ref_plan_actions dans prod_governance.registry) sont conçues pour évoluer dans le temps. 
Une table de référence n'est pas figée : un Data Owner peut changer de poste ou valider un périmètre, un nouveau workspace peut être rattaché, une anomalie peut passer de OUVERT à CLOS, 
et une action peut passer de A_LANCER à TERMINE.

Objectif : 
Mise à jour ciblée (UPDATE ou MERGE piloté par une table/fichier de mise à jour) : lorsqu'une valeur change (ex. signature d'un Data Owner, changement de statut d'une anomalie 
ou d'une action), on exécute un UPDATE ciblé sur la clé primaire en renseignant systématiquement updated_by = current_user() et updated_at = current_timestamp()
Les vues d'export (v_synthese_domaine_c01, v_anomalies_et_actions_c01) reflètent immédiatement ces mises à jour pour la génération du classeur Excel ou des reportings

Préalable: 


======================================================================================================================================================================================================--*/ 

-- A. Enregistrer la validation d'un Data Owner après le comité C01
-- Lors des reunions si un Data owner confirme(valide) les résultats de la cartographie(01_Synthèse_Validation)on fait update de prod_governance.registry.ref_data_owners

UPDATE prod_governance.registry.ref_data_owners
SET validation_status = 'VALIDE',
    validation_date   = DATE '2026-12-12',
    updated_by        = current_user(),
    updated_at        = current_timestamp()
WHERE owner_rule_id = 'OWN-01';

-- B. Passer une anomalie en cours ou close après remédiation
-- Des lors qu'une anomalie a été corrigé il faut necessaire enregistrer l'iinformation dans la table prod_governance.registry.ref_anomalies_registre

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
