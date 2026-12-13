/*==========================================================================================================================================================================================================================
                                                                  sql_c01/00_socle

00_socle.sql : catalogue de gouvernance, schémas, droits et référentiels humains C01. Idempotent.
00_socle.sql est un script d'infrastructure/socle (souvent déployé une fois ou via un pipeline socle), alors que la vie des référentiels est opérationnelle et continue.
-- Pré-requis hors SQL (admin compte) : activer les system schemas access, lakeflow, query, compute
-- via l'API "system schemas" du metastore (région France Central).
-- Ordre d'exécution : 1/5
==========================================================================================================================================================================================================================*/

CREATE CATALOG IF NOT EXISTS prod_governance
  COMMENT 'Registres, audit, policies ABAC, sharing';

CREATE SCHEMA IF NOT EXISTS prod_governance.registry
  COMMENT 'Registres : DDL, rétention, contrats, référentiels et anomalies';
CREATE SCHEMA IF NOT EXISTS prod_governance.abac
  COMMENT 'Fonctions de masque et de filtre';
CREATE SCHEMA IF NOT EXISTS prod_governance.audit
  COMMENT 'Archive des audit logs';
CREATE SCHEMA IF NOT EXISTS prod_governance.lineage
  COMMENT 'Vues de lineage et impact';
CREATE SCHEMA IF NOT EXISTS prod_governance.sharing
  COMMENT 'Vues exposées via Delta Sharing';

-- Droits de base sur le catalogue et schémas
GRANT USE CATALOG, USE SCHEMA, SELECT ON CATALOG prod_governance TO `GRP_DBX_STEWARDS_PROD`;
GRANT USE CATALOG, USE SCHEMA, SELECT ON SCHEMA prod_governance.audit TO `GRP_DBX_AUDITORS`;
GRANT USE CATALOG ON CATALOG prod_governance TO `GRP_DBX_AUDITORS`;

-- Les fonctions ABAC doivent être exécutables par tous les lecteurs concernés
GRANT USE SCHEMA, EXECUTE ON SCHEMA prod_governance.abac TO `account users`;
GRANT USE CATALOG ON CATALOG prod_governance TO `account users`;

-- Écriture des jobs / pipelines
GRANT USE CATALOG, USE SCHEMA, SELECT, MODIFY, CREATE TABLE ON CATALOG prod_governance TO `GRP_DBX_SP_PIPELINES`;

/*==========================================================================================================================================================================================================================
                                                  TABLES DE RÉFÉRENTIEL & SUIVI HUMAIN (évitent la ressaisie à chaque run)

 OBJECTIFS:
 Les tables de reference permettent de séparer les données extraites automatiquement d'Unity Catalog des données saisies ou validées humainement, et de les joindre proprement sans écraser le travail des Data Owners ou des Stewards.
 Isoler les colonnes « Saisie / Métier » des colonnes « Extraction UC » : dans prod_governance.registry, stockez les référentiels humains (mapping workspace_id, data_owners, anomalies_registre, plan_actions)
 dans des tables dédiées et faites des LEFT JOIN lors de la génération des vues/exports. Ainsi, réexécuter les requêtes d'extraction n'écrase pas le travail manuel.
==========================================================================================================================================================================================================================*/

-- 1. Référentiel des Workspaces et règles de binding attendues
CREATE TABLE IF NOT EXISTS prod_governance.registry.ref_workspaces (
    workspace_id BIGINT NOT NULL,
    workspace_name STRING NOT NULL,
    environment STRING NOT NULL,
    metastore_region STRING,
    expected_binding_policy STRING,
    updated_by STRING,
    updated_at TIMESTAMP
) USING DELTA
COMMENT 'Référentiel humain de mapping workspace_id -> workspace_name et politiques attendues';

-- 2. Référentiel des Data Owners métiers et statuts de validation
CREATE TABLE IF NOT EXISTS prod_governance.registry.ref_data_owners (
    owner_rule_id STRING NOT NULL,
    catalog_name STRING NOT NULL,
    schema_name STRING,
    table_name STRING,
    business_domain STRING,
    data_owner_name STRING,
    data_owner_role STRING,
    regulatory_scope STRING,
    validation_status STRING,
    validation_date DATE,
    updated_by STRING,
    updated_at TIMESTAMP
) USING DELTA
COMMENT 'Référentiel humain des Data Owners métiers et validations par périmètre';

-- 3. Référentiel humain de qualification des anomalies C01
CREATE TABLE IF NOT EXISTS prod_governance.registry.ref_anomalies_registre (
    anomaly_id STRING NOT NULL,
    detection_key STRING,
    severity STRING,
    Anomalie STRING, 
    Qualification STRING,
    governance_category STRING,
    impacted_asset STRING,
    gap_description STRING,
    regulatory_risk STRING,
    remediation_workstream STRING,
    action_owner STRING,
    status STRING,
    analyst_notes STRING,
    updated_by STRING,
    updated_at TIMESTAMP
) USING DELTA
COMMENT 'Registre humain/qualifié des anomalies et écarts de gouvernance C01';

-- 4. Référentiel humain du plan de recommandations et suivi d'exécution
CREATE TABLE IF NOT EXISTS prod_governance.registry.ref_plan_actions (
    action_id STRING NOT NULL,
    priority STRING,
    workstream STRING,
    linked_anomaly_id STRING,
    recommended_action STRING,
    sql_or_deliverable STRING,
    target_due_date STRING,
    action_owner STRING,
    status STRING,
    updated_by STRING,
    updated_at TIMESTAMP
) USING DELTA
COMMENT 'Plan d actions humain et suivi d avancement des recommandations C01';

/*=================================================================================================================================================================================================================
                                                ALIMENTATION IDEMPOTENTE DES RÉFÉRENTIELS (MERGE INTO)
OBJECTIFS:
 ! Ces valeurs doivent etre adapter selon le contexte de l'entreprise

- 00_socle.sql est un script d'infrastructure/socle (souvent déployé une fois ou via un pipeline socle), alors que la vie des référentiels est opérationnelle et continue.
- Pas d'écrasement accidentel : en passant par des requêtes ciblées (INSERT pour du nouveau, UPDATE pour du changement) et en renseignant updated_by = current_user() et updated_at = current_timestamp(), 
vous gardez un historique propre (DESCRIBE HISTORY) sans risquer de réinitialiser les autres lignes.
- Possibilité d'ajouter la nouvelle clé dans le MERGE d'init (optionnel) : si vous mettez aussi la nouvelle entrée dans le script d'initialisation, faites-le uniquement en WHEN NOT MATCHED THEN INSERT 
afin qu'une future réexécution sur un nouvel environnement ne l'oublie pas, tout en ne touchant pas aux lignes déjà modifiées.
                                                       MISE A JOUR: 
ATTENTION:          Les modifications de l'alimentation ne se font pas directement dans ce fichier 00_socle
L'initialisation / le script de démarrage contient souvent des valeurs par défaut (par exemple : validation_status = 'EN_ATTENTE_VALIDATION', validation_date = NULL, status = 'OUVERT', status = 'A_LANCER').
Après une première initialisation (saisie initiale des valeurs) tous les changements sur les tables registry seront faits par un UPDATE(Updates.sql ou validation.sql) généralement après chaque réunion et validation des métiers.
La vie réelle du projet apporte des modifications humaines (par exemple : M. Laurent Moreau valide OWN-01 le 2026-12-11, ou l'anomalie ANO-01 passe à CLOS après révocation des droits).
Si après reunion et execution du fichier validation.sql quelqu'un réexecute l'alimentation des tables registry avec des INSERT OVERWRITE ou MERGE AVEC MATCHED alors 
les validation seront écrasées si certaines conditions sont pas respectées.

A EVITER: Les ecrasements

         INSERT OVERWRITE --> MAUVAIS À NE JAMAIS FAIRE sur une table de référence : Il écrase toute la table et remet validation_status à 'EN_ATTENTE_VALIDATION' 
         WHEN MERGE AVEC MATCHED --> MAUVAIS À NE JAMAIS FAIRE sur une table de référence : dès qu'une ligne correspond (OWN-01), elle écrase la validation et la date saisies

A FAIRE: MERGE avec WHEN NOT MATCHED pour les nouvelles lignes + UPDATE pour les changements sur les lignes de tables registry deja existantes
confert le fichier updates.sql.

          NOT MATCHED THEN INSERT --> BON : n'ajoute que les nouvelles règles absentes, sans toucher aux lignes déjà modifiées(Au cas où on aurait un sizième Data owners('OWN-06') ou une énième anomalie(AN
          UPDATE------------------------> BON : pour enregistrer une décision humaine, on fait un UPDATE ciblé

=================================================================================================================================================================================================================*/
-- Liste des workspace obtenue depuis Account databricks
MERGE INTO prod_governance.registry.ref_workspaces AS tgt
USING (
    SELECT 1001001 AS workspace_id, 'ws-auto-dev'  AS workspace_name, 'DEV'  AS environment, 'France Central' AS metastore_region, 'DEV_ONLY'           AS expected_binding_policy
    UNION ALL
    SELECT 1002002 AS workspace_id, 'ws-auto-uat'  AS workspace_name, 'UAT'  AS environment, 'France Central' AS metastore_region, 'UAT_ONLY_SYNTHETIC' AS expected_binding_policy
    UNION ALL
    SELECT 1003003 AS workspace_id, 'ws-auto-prod' AS workspace_name, 'PROD' AS environment, 'France Central' AS metastore_region, 'PROD_RW_RESTRICTED' AS expected_binding_policy
) AS src
ON tgt.workspace_id = src.workspace_id
WHEN MATCHED THEN UPDATE SET
    tgt.workspace_name          = src.workspace_name,
    tgt.environment             = src.environment,
    tgt.metastore_region        = src.metastore_region,
    tgt.expected_binding_policy = src.expected_binding_policy,
    tgt.updated_by              = current_user(),
    tgt.updated_at              = current_timestamp()
WHEN NOT MATCHED THEN INSERT (
    workspace_id, workspace_name, environment, metastore_region, expected_binding_policy, updated_by, updated_at
) VALUES (
    src.workspace_id, src.workspace_name, src.environment, src.metastore_region, src.expected_binding_policy, current_user(), current_timestamp()
);

MERGE INTO prod_governance.registry.ref_data_owners AS tgt
USING (
    SELECT 'OWN-01' AS owner_rule_id, 'prod_manufacturing' AS catalog_name, NULL             AS schema_name, NULL AS table_name, 'Production & Usines (Bron, Douai, Valenciennes)' AS business_domain, 'M. Laurent Moreau'   AS data_owner_name, 'Directeur Industriel'     AS data_owner_role, 'RGPD / IATF_16949'     AS regulatory_scope, 'EN_ATTENTE_VALIDATION' AS validation_status, CAST(NULL AS DATE) AS validation_date
    UNION ALL
    SELECT 'OWN-02', 'prod_manufacturing', 'silver_qualite', NULL, 'Contrôle Qualité Usines',                         'M. Henri Delacroix',  'Directeur Qualité & R&D',  'IATF_16949_15Y / RGPD', 'EN_ATTENTE_VALIDATION', CAST(NULL AS DATE)
    UNION ALL
    SELECT 'OWN-03', 'prod_supply_chain',  NULL,             NULL, 'Supply Chain & Logistique',                        'Mme Claire Lefèvre',  'Directrice Supply Chain',  'RGPD / IATF_16949',     'EN_ATTENTE_VALIDATION', CAST(NULL AS DATE)
    UNION ALL
    SELECT 'OWN-04', 'prod_rd_qualite',    NULL,             NULL, 'R&D, Homologation & Traçabilité Sécurité',         'M. Henri Delacroix',  'Directeur Qualité & R&D',  'IATF_16949_15Y / RGPD', 'EN_ATTENTE_VALIDATION', CAST(NULL AS DATE)
    UNION ALL
    SELECT 'OWN-05', 'prod_governance',    NULL,             NULL, 'Gouvernance & Socle Transverse',                   'CDO / Lead Architecte','Gouvernance Data ETI',    'SOCLE_GOUVERNANCE',     'VALIDE',                DATE '2026-12-08'
) AS src
ON tgt.owner_rule_id = src.owner_rule_id
WHEN NOT MATCHED THEN INSERT (
    owner_rule_id, catalog_name, schema_name, table_name, business_domain,
    data_owner_name, data_owner_role, regulatory_scope, validation_status, validation_date, updated_by, updated_at
) VALUES (
    src.owner_rule_id, src.catalog_name, src.schema_name, src.table_name, src.business_domain,
    src.data_owner_name, src.data_owner_role, src.regulatory_scope, src.validation_status, src.validation_date, current_user(), current_timestamp()
);

MERGE INTO prod_governance.registry.ref_anomalies_registre AS tgt
USING (
    SELECT 'ANO-01' AS anomaly_id, 'ANO_PUBLIC_SELECT' AS detection_key, 'CRITIQUE' AS severity,
           'ANO-01 – Permissions excessives sur les données personnelles' AS Anomalie,
           "ANO-01 si l'accès est effectivement trop large et expose des données personnelles sans justification" AS Qualification,  
           'Permissions & RGPD' AS governance_category,
           'prod_manufacturing.bronze_mes.raw_operator_badges' AS impacted_asset,
           'SELECT accordé à account users sur bronze_mes exposant matricules et identités opérateurs.' AS gap_description,
           'Violation RGPD (Art. 5 & 32).' AS regulatory_risk, 'C01 + C03' AS remediation_workstream, 'Admin UC / RSSI' AS action_owner, 'OUVERT' AS status,
           'À révoquer en P0 avant déploiement ABAC complet.' AS analyst_notes
    UNION ALL
    SELECT 'ANO-02', 'ANO_UAT_BINDING', 'CRITIQUE', 
           'ANO-02 – Binding UAT vers un catalogue PROD', 
           "ANO-02 si un workspace UAT dispose effectivement d'un accès incompatible avec la politique d'isolation définie",
           'Isolation Environnements', 'ws-auto-uat -> prod_manufacturing',
           'Binding READ_ONLY de prod_manufacturing vers ws-auto-uat exposant des données PROD en recette.',
           'Fuite de données de production vers environnement non-prod (RGPD).', 'C01', 'Admin UC', 'OUVERT',
           'Remplacer par jeu de données anonymisé/synthétique dans uat_manufacturing.'
    UNION ALL
    SELECT 'ANO-03', 'ANO_EXPORT_HORS_UC', 'CRITIQUE', 
           'ANO-03 – Export CSV hors Unity Catalog',
           'ANO-03 si un export non autorisé ou insuffisamment tracé est confirmé'
           'Exfiltration & Traçabilité', 'prod_rd_qualite.gold_tracabilite_pieces.genealogie_pieces_securite',
           'Export CSV ad-hoc hors Unity Catalog (nb-884) par un utilisateur humain sur des données avec VIN.',
           'Perte de traçabilité d accès VIN (RGPD) et fuite OEM.', 'C05 + C06', 'Data Steward R&D', 'OUVERT',
           'Migrer vers une vue sécurisée exposée via Delta Sharing.'
    UNION ALL
    SELECT 'ANO-04', 'ANO_USER_OWNER', 'HAUTE',
           "ANO-04 – Propriétaire individuel et identité nominative d'un job",
           "ANO-04 si l'exploitation dépend d'une identité individuelle sans dispositif de continuité approprié",
           'Ownership & Identités', 'prod_manufacturing.silver_qualite.non_conformites_ligne (job-115)',
           'Propriétaire individuel (user.jean.dupont@auto-eti.fr) et job exécuté sous identité nominative.',
           'Rupture d exploitation et non-conformité standards UC.', 'C01 / C02', 'Lead Data Engineer', 'OUVERT',
           'Basculer vers groupe Entra ID et Service Principal dédié.'
    UNION ALL
    SELECT 'ANO-05', 'ANO_MISSING_DESC_OWNER', 'HAUTE', 
           'ANO-05 – Tables PII sans description ni Data Owner',
           'ANO-05 lorsque la documentation métier et la responsabilité ne sont pas suffisamment établies',
           'Documentation & Métadonnées', 'raw_operator_badges, raw_supplier_contacts, raw_telemetry_vehicules_test',
           'Tables PII sans description SQL ni Data Owner métier déclaré.',
           'Traçabilité des finalités incomplète (RGPD Art. 30).', 'C01 / C02', 'Data Stewards Domaines', 'OUVERT',
           'À renseigner lors de la revue avec les Data Owners.'
    UNION ALL
    SELECT 'ANO-06', 'ANO_MISSING_RLS', 'HAUTE', 
           'ANO-06 – Absence de Row Filter inter-usines',
           "ANO-06 si un utilisateur peut consulter les données d'une usine qui ne relève pas de son périmètre",
           'Contrôle d Accès Granulaire', 'prod_manufacturing.gold_oee.fact_oee_journalier',
           'Groupes usines (BRON, DOUAI) avec SELECT sans filtre de ligne inter-sites.',
           'Cloisonnement des données par usine non appliqué.', 'C03', 'Architecte Gouvernance', 'OUVERT',
           'Mettre en place un Row Filter ABAC sur code_usine.'
    UNION ALL
    SELECT 'ANO-07', 'ANO_ENV_DRIFT', 'HAUTE', 
            'ANO-07 – Dérive entre DEV, UAT et PROD',
            "ANO-07 lorsque les divergences compromettent les tests ou les déploiements",
           'Parité DEV / UAT / PROD', 'raw_supplier_contacts & raw_operator_badges',
           'Tables critiques absentes en DEV/UAT ou présentant une dérive de colonne.',
           'Tests de non-régression et ABAC incomplets.', 'C02', 'Lead Data Engineer', 'OUVERT',
           'Industrialiser la promotion DDL via DABs.'
    UNION ALL
    SELECT 'ANO-08', 'ANO_LEGACY_PARQUET', 'MOYENNE', 
           'ANO-08 – Table Parquet legacy et rétention IATF'
           "ANO-08 si les dispositifs de conservation, d'intégrité et de traçabilité ne répondent pas aux exigences applicables",
           'Format & Rétention IATF', 'prod_rd_qualite.silver_homologation.dossiers_homologation_ue',
           'Table EXTERNAL au format Parquet legacy sans politique de rétention 15 ans automatisée.',
           'Preuve d intégrité et rétention IATF 16949 fragile.', 'C02 + C04', 'Data Steward Qualité', 'OUVERT',
           'Convertir vers Delta et appliquer les règles de rétention 15 ans.'
) AS src
ON tgt.anomaly_id = src.anomaly_id
WHEN NOT MATCHED THEN INSERT (
    anomaly_id, detection_key, severity, Anomalie, Qualification, governance_category, impacted_asset,
    gap_description, regulatory_risk, remediation_workstream, action_owner, status, analyst_notes, updated_by, updated_at
) VALUES (
    src.anomaly_id, src.detection_key, src.severity, src.Anomalie, src.Qualification, src.governance_category, src.impacted_asset,
    src.gap_description, src.regulatory_risk, src.remediation_workstream, src.action_owner, src.status, src.analyst_notes, current_user(), current_timestamp()
);

MERGE INTO prod_governance.registry.ref_plan_actions AS tgt
USING (
    SELECT 'ACT-01' AS action_id, 'P0' AS priority, 'C01' AS workstream, 'ANO-01' AS linked_anomaly_id,
           'Révoquer SELECT sur prod_manufacturing.bronze_mes pour account users et restreindre à GRP_DBX_DATA_ENGINEERS.' AS recommended_action,
           'REVOKE SELECT ON SCHEMA prod_manufacturing.bronze_mes FROM `account users`;' AS sql_or_deliverable,
           'J+2' AS target_due_date, 'Admin UC' AS action_owner, 'A_LANCER' AS status
    UNION ALL
    SELECT 'ACT-02', 'P0', 'C01', 'ANO-02',
           'Retirer le binding READ_ONLY de prod_manufacturing sur ws-auto-uat.',
           'Workspace Binding : supprimer ws-auto-uat de prod_manufacturing',
           'J+2', 'Admin UC', 'A_LANCER'
    UNION ALL
    SELECT 'ACT-03', 'P1', 'C01', 'ANO-04',
           'Transférer l ownership vers les groupes Entra ID, migrer job-115 sur Service Principal et compléter les commentaires.',
           'ALTER TABLE ... SET OWNER TO ...; COMMENT ON TABLE ...;',
           'S1', 'Lead Data Engineer', 'PLANIFIE'
    UNION ALL
    SELECT 'ACT-04', 'P1', 'C01', 'ANO-05',
           'Faire valider la cartographie L01 par les Data Owners et mettre à jour ref_data_owners.',
           'Validation comité C01 + UPDATE ref_data_owners',
           'Fin S1', 'Lead Gouvernance', 'PLANIFIE'
    UNION ALL
    SELECT 'ACT-05', 'P1', 'C02', 'ANO-07',
           'Aligner les DDL DEV/UAT/PROD via DABs et versionner dans prod_governance.registry.',
           'Bundle DABs + registres DDL',
           'S2', 'Lead Data Engineer', 'PLANIFIE'
    UNION ALL
    SELECT 'ACT-06', 'P2', 'C03', 'ANO-01',
           'Déployer tags UC et politiques ABAC (masquage PII/VIN + Row Filter usine) dans prod_governance.abac.',
           'ALTER TABLE ... SET TAGS / MASK / ROW FILTER',
           'S3', 'Architecte Gouvernance', 'PLANIFIE'
    UNION ALL
    SELECT 'ACT-07', 'P2', 'C04', 'ANO-08',
           'Convertir dossiers_homologation_ue en Delta et appliquer les règles de rétention IATF 15 ans / purge RGPD.',
           'CONVERT TO DELTA + TBLPROPERTIES rétention',
           'S4', 'Data Steward Qualité', 'PLANIFIE'
    UNION ALL
    SELECT 'ACT-08', 'P3', 'C05 / C06', 'ANO-03',
           'Archiver les audit logs dans prod_governance.audit et remplacer l export CSV nb-884 par Delta Sharing.',
           'CREATE SHARE ... + vue prod_governance.sharing',
           'S5', 'Architecte Gouvernance', 'PLANIFIE'
) AS src
ON tgt.action_id = src.action_id
WHEN NOT MATCHED THEN INSERT (
    action_id, priority, workstream, linked_anomaly_id, recommended_action,
    sql_or_deliverable, target_due_date, action_owner, status, updated_by, updated_at
) VALUES (
    src.action_id, src.priority, src.workstream, src.linked_anomaly_id, src.recommended_action,
    src.sql_or_deliverable, src.target_due_date, src.action_owner, src.status, current_user(), current_timestamp()
);
