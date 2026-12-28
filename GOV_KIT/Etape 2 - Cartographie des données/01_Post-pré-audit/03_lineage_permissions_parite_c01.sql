                       -- Lignage, permissions & parité (02_lineage_permissions_parite_c01.sql) :
-- 03_lineage_permissions_parite_c01.sql : lignage/jobs, permissions et parité DEV/UAT/PROD
-- Ordre d'exécution : 4/5

-- 1. Lignage & Jobs avec rattachement Data Owner via LEFT JOIN ref_data_owners
SELECT current_date() AS snapshot_date,
       COALESCE(l.source_table_full_name, 'SOURCE_EXTERNE') AS source_table,
       COALESCE(l.target_table_full_name, 'EXPORT_EXTERNE') AS target_table,
       l.entity_type AS orchestration_type,
       l.entity_id   AS job_id,
       COALESCE(j.name, 'Notebook Ad-Hoc') AS job_name,
       j.run_as_user_name AS run_as_identity,
       COALESCE(rdo.data_owner_name, 'NON DÉCLARÉ') AS source_data_owner,
       COUNT(*) AS runs_30d,
       MAX(l.event_time) AS last_run,
       CASE
         WHEN j.run_as_user_name LIKE 'user.%' AND l.target_table_full_name IS NULL THEN 'ANOMALIE (Export manuel)'
         WHEN j.run_as_user_name LIKE 'user.%' THEN 'ANOMALIE (Run As User Humain)'
         ELSE 'CONFORME'
       END AS job_compliance_status
FROM system.access.table_lineage l
LEFT JOIN system.lakeflow.jobs j
  ON l.entity_id = CAST(j.job_id AS STRING)
LEFT JOIN prod_governance.registry.ref_data_owners rdo
  ON element_at(split(l.source_table_full_name, '\.'), 1) = rdo.catalog_name
 AND (rdo.schema_name IS NULL OR rdo.schema_name = element_at(split(l.source_table_full_name, '\.'), 2))
WHERE l.event_date >= current_date() - INTERVAL 30 DAYS
  AND (l.source_table_full_name LIKE 'prod_%' OR l.target_table_full_name LIKE 'prod_%')
GROUP BY ALL
ORDER BY runs_30d DESC;

-- 2. Permissions effectives UC
SELECT 'CATALOG' AS securable_type, catalog_name AS object_path, grantee, privilege_type, inherited_from
FROM system.information_schema.catalog_privileges WHERE catalog_name LIKE 'prod_%'
UNION ALL
SELECT 'SCHEMA', CONCAT(catalog_name, '.', schema_name), grantee, privilege_type, inherited_from
FROM system.information_schema.schema_privileges WHERE catalog_name LIKE 'prod_%'
UNION ALL
SELECT 'TABLE', CONCAT(table_catalog, '.', table_schema, '.', table_name), grantee, privilege_type, inherited_from
FROM system.information_schema.table_privileges WHERE table_catalog LIKE 'prod_%'
ORDER BY object_path, grantee;

-- 3. Parité DEV / UAT / PROD
WITH env_tables AS (
  SELECT regexp_replace(table_catalog, '^(dev|uat|prod)_', '') AS domain_name,
         table_schema,
         table_name,
         MAX(CASE WHEN table_catalog LIKE 'dev_%'  THEN table_type END) AS in_dev,
         MAX(CASE WHEN table_catalog LIKE 'uat_%'  THEN table_type END) AS in_uat,
         MAX(CASE WHEN table_catalog LIKE 'prod_%' THEN table_type END) AS in_prod
  FROM system.information_schema.tables
  WHERE table_schema != 'information_schema'
    AND table_catalog NOT LIKE '%governance%'
  GROUP BY 1, 2, 3
)
SELECT * FROM env_tables
WHERE in_dev IS NULL OR in_uat IS NULL OR in_prod IS NULL
ORDER BY domain_name, table_schema, table_name;
