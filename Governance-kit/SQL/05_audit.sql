-- 05_audit.sql : archivage de l'audit (system tables ~365 j) et requêtes de contrôle
CREATE TABLE IF NOT EXISTS prod_governance.audit.audit_log_archive AS
SELECT * FROM system.access.audit WHERE 1=0;

-- Job quotidien idempotent : archive J-1 et J-2 (rattrapage)
MERGE INTO prod_governance.audit.audit_log_archive t
USING (SELECT * FROM system.access.audit WHERE event_date >= current_date() - 2) s
ON t.event_id = s.event_id
WHEN NOT MATCHED THEN INSERT *;
