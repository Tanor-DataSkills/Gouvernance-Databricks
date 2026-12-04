-- 03_retention.sql : registre de rétention + journal des purges
CREATE TABLE IF NOT EXISTS prod_governance.registry.retention_policy (
  table_fqn STRING, retention_class STRING, date_column STRING, retention_days INT,
  action STRING COMMENT 'DELETE | ANONYMIZE | ARCHIVE | NONE',
  legal_hold BOOLEAN, validated_by STRING, validated_on DATE, comment STRING
);
CREATE TABLE IF NOT EXISTS prod_governance.registry.retention_run_log (
  run_ts TIMESTAMP, table_fqn STRING, rows_affected BIGINT, action STRING, status STRING, details STRING
);
CREATE TABLE IF NOT EXISTS prod_governance.registry.erasure_requests (
  request_id STRING, received_on DATE, subject_type STRING COMMENT 'operateur | contact_fournisseur | proprietaire_vehicule',
  subject_key STRING COMMENT 'matricule / contact id / hash VIN', status STRING, completed_on DATE, evidence STRING
);

-- Garde-fou : la purge ne s'exécute que sur des lignes VALIDÉES par le DPO
CREATE OR REPLACE VIEW prod_governance.registry.v_retention_executable AS
SELECT * FROM prod_governance.registry.retention_policy
WHERE legal_hold = false AND action IN ('DELETE','ANONYMIZE') AND validated_on IS NOT NULL;

-- Tables dont la durée de time travel dépasse la cible (30 j de log, 7 j de fichiers supprimés)
-- À appliquer sur les tables PII :
-- ALTER TABLE <fqn> SET TBLPROPERTIES ('delta.logRetentionDuration'='interval 30 days','delta.deletedFileRetentionDuration'='interval 7 days');

-- KPI rétention
CREATE OR REPLACE VIEW prod_governance.registry.v_kpi_retention AS
SELECT date_trunc('month', run_ts) AS mois,
       COUNT(*) AS nb_runs, SUM(CASE WHEN status='OK' THEN 1 ELSE 0 END) AS nb_ok,
       SUM(rows_affected) AS lignes_traitees
FROM prod_governance.registry.retention_run_log GROUP BY 1;
