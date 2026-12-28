
/*======================================================================================================================================================================================================
                                                           UPDATE status après reunions Validation/modification

Le script 00_socle.sql sert à initialiser le socle (catalogue, schémas, droits, création des tables et chargement initial de démarrage). Une fois la production lancée, ajouter un nouveau Data Owner 
ou un nouvel incident/anomalie au fil de l'eau se fait directement sur les tables de prod_governance.registry (ref_data_owners, ref_anomalies_registre, ref_plan_actions).

Après chaque point - Mise à jour des status de validation - des status des anomalies - des status des actions faites

Les tables de référence (ref_workspaces, ref_data_owners, ref_anomalies_registre, ref_plan_actions dans prod_governance.registry) sont conçues pour évoluer dans le temps. 
Une table de référence n'est pas figée : un Data Owner peut changer de poste ou valider un périmètre, un nouveau workspace peut être rattaché, une anomalie peut passer de OUVERT à CLOS, 
et une action peut passer de A_LANCER à TERMINE.

Objectif : 
- Mise à jour ciblée (UPDATE ou MERGE piloté par une table/fichier de mise à jour) : 
lorsqu'une valeur change (ex. signature d'un Data Owner, changement de statut d'une anomalie 
ou d'une action), on exécute un UPDATE ciblé sur la clé primaire en renseignant systématiquement updated_by = current_user() et updated_at = current_timestamp()
Les vues d'export (v_synthese_domaine_c01, v_anomalies_et_actions_c01) reflètent immédiatement ces mises à jour pour la génération du classeur Excel ou des reportings
- Ajoute que les nouvelles règles absentes, sans toucher aux lignes déjà modifiées

- 00_socle.sql est un script d'infrastructure/socle (souvent déployé une fois ou via un pipeline socle), alors que la vie des référentiels est opérationnelle et continue.
- Pas d'écrasement accidentel : en passant par des requêtes ciblées (INSERT pour du nouveau, UPDATE pour du changement) et en renseignant updated_by = current_user() et updated_at = current_timestamp(), 
vous gardez un historique propre (DESCRIBE HISTORY) sans risquer de réinitialiser les autres lignes.
- Possibilité d'ajouter la nouvelle clé dans le MERGE d'init (optionnel) : si vous mettez aussi la nouvelle entrée dans le script d'initialisation, faites-le uniquement en WHEN NOT MATCHED THEN INSERT 
afin qu'une future réexécution sur un nouvel environnement ne l'oublie pas, tout en ne touchant pas aux lignes déjà modifiées.
                                                       
MISE A JOUR: 

Quelle opération faire selon le cas ?

Nouveau Data Owner ou nouveau périmètre (ref_data_owners) : vous insérez une nouvelle règle (ex. OWN-06) avec INSERT ou MERGE (WHEN NOT MATCHED THEN INSERT). Si le Data Owner existe déjà mais change de rôle ou valide son périmètre, vous faites un UPDATE ciblé sur owner_rule_id.

Nouvel incident / nouvelle anomalie (ref_anomalies_registre) : vous insérez une nouvelle ligne (ex. ANO-09) avec INSERT ou MERGE (WHEN NOT MATCHED THEN INSERT). Si l'anomalie existe déjà et évolue (OUVERT -> EN_COURS -> CLOS), vous faites un UPDATE ciblé sur anomaly_id.

Nouvelle action corrective associée (ref_plan_actions) : vous insérez la nouvelle action (ex. ACT-09) avec INSERT ou MERGE (WHEN NOT MATCHED THEN INSERT), puis vous suivez son avancement par UPDATE sur action_id.


Ci-dessous des exemples types de requetes réutilisables selon contexte pour mettre à jour les tables registry.
======================================================================================================================================================================================================--*/ 
--- A. Déclarer un nouvel incident / anomalie (`ref_anomalies_registre`)

-- 1. Vérifier que la detection_key existe bien dans le catalogue
SELECT detection_key, governance_category, default_severity, anomaly_type_label, recommended_action
FROM prod_governance.registry.ref_catalogue_anomalies
WHERE detection_key = 'ANO_DIRECT_USER_GRANT';

-- 2. Déclarer la nouvelle anomalie de manière idempotente
MERGE INTO prod_governance.registry.ref_anomalies_registre AS tgt
USING (
    SELECT 'ANO-09'                                              AS anomaly_id,
           'ANO_DIRECT_USER_GRANT'                               AS detection_key,
           CAST(NULL AS STRING)                                  AS severity,              -- hérite de default_severity si NULL
           CAST(NULL AS STRING)                                  AS governance_category, -- hérite du catalogue si NULL
           'prod_supply_chain.silver_logistique.flux_lots_composants' AS impacted_asset,
           'Accès SELECT accordé directement à un compte nominatif plutôt qu à un groupe SCIM.' AS gap_description,
           CAST(NULL AS STRING)                                  AS regulatory_risk,     -- hérite de primary_risk si NULL
           CAST(NULL AS STRING)                                  AS remediation_workstream,
           'Admin UC'                                            AS action_owner,
           'OUVERT'                                              AS status,
           'Constaté lors de l audit des droits sur silver_logistique le 2026-12-13.' AS analyst_notes
) AS src
ON tgt.anomaly_id = src.anomaly_id
WHEN NOT MATCHED THEN INSERT (
    anomaly_id, detection_key, severity, governance_category,
    impacted_asset, gap_description, regulatory_risk, remediation_workstream,
    action_owner, status, analyst_notes, updated_by, updated_at
) VALUES (
    src.anomaly_id, src.detection_key, src.severity, src.governance_category,
    src.impacted_asset, src.gap_description, src.regulatory_risk, src.remediation_workstream,
    src.action_owner, src.status, src.analyst_notes, current_user(), current_timestamp()
);

-- 3. Contrôler le rendu consolidé dans la vue d'export
SELECT *
FROM prod_governance.registry.v_anomalies_et_actions_c01
WHERE anomaly_id = 'ANO-09';

--- B. Ajouter un nouveau Data Owner (ref_data_owners)
  
INSERT INTO prod_governance.registry.ref_data_owners
(
    owner_rule_id, catalog_name, schema_name, table_name,
    business_domain, data_owner_name, data_owner_role,
    regulatory_scope, validation_status, validation_date,
    updated_by, updated_at
)
VALUES
(
    'OWN-06',
    'prod_rd_qualite',
    'gold_tracabilite_pieces',
    NULL,
    'Traçabilité Sécurité 15 Ans (Rappels & Homologation)',
    'M. Henri Delacroix',
    'Directeur Qualité & R&D',
    'IATF_16949_15Y / RGPD',
    'EN_ATTENTE_VALIDATION',
    NULL,
    current_user(),
    current_timestamp()
);

--- C. Mettre à jour ensuite l'incident ou la validation (`UPDATE` ciblé)

-- Passage de l'incident ANO-09 en cours de résolution puis clôture
UPDATE prod_governance.registry.ref_anomalies_registre
SET status        = 'CLOS',
    analyst_notes = CONCAT(COALESCE(analyst_notes, ''), ' | Flux MES Douai rétabli et données rejouées le 2026-12-11.'),
    updated_by    = current_user(),
    updated_at    = current_timestamp()
WHERE anomaly_id = 'ANO-09';


-- D. Enregistrer la validation d'un Data Owner après le comité C01
-- Lors des reunions si un Data owner confirme(valide) les résultats de la cartographie(01_Synthèse_Validation)on fait update de prod_governance.registry.ref_data_owners

UPDATE prod_governance.registry.ref_data_owners
SET validation_status = 'VALIDE',
    validation_date   = DATE '2026-12-12',
    updated_by        = current_user(),
    updated_at        = current_timestamp()
WHERE owner_rule_id = 'OWN-01';

-- E. Passer une anomalie en cours ou close après remédiation
-- Des lors qu'une anomalie a été corrigé il faut necessaire enregistrer l'iinformation dans la table prod_governance.registry.ref_anomalies_registre

UPDATE prod_governance.registry.ref_anomalies_registre
SET status        = 'CLOS',
    analyst_notes = CONCAT(COALESCE(analyst_notes, ''), ' | Privilège SELECT account users révoqué le 2026-12-11.'),
    updated_by    = current_user(),
    updated_at    = current_timestamp()
WHERE anomaly_id = 'ANO-01';

-- F. Mettre à jour l'avancement d'une action du plan de recommandations

UPDATE prod_governance.registry.ref_plan_actions
SET status     = 'TERMINE',
    updated_by = current_user(),
    updated_at = current_timestamp()
WHERE action_id = 'ACT-01';

-- G. Consulter l'historique des modifications d'une table de référence (Delta Time Travel)
DESCRIBE HISTORY prod_governance.registry.ref_data_owners;
