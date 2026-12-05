SELECT
  l.source_table_full_name,
  l.target_table_full_name,
  l.entity_type,
  l.entity_id AS job_or_query_id,
  j.name AS job_name,
  j.run_as_user_name
FROM system.access.table_lineage l
LEFT JOIN system.lakeflow.jobs j
  ON l.entity_id = CAST(j.job_id AS STRING)
WHERE l.target_table_full_name LIKE 'prod_%'
   OR l.source_table_full_name LIKE 'prod_%';
