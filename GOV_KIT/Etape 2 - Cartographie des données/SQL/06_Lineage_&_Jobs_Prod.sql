/*==============================================================================================================================================================================================
                                                                   06_Lineage_&_Jobs_Prod: Lignage & Jobs Consommant les Tables Critiques

                                                                  Sources : system.access.table_lineage & system.lakeflow.jobs
Objectif :
Check list 10/13: Rapprocher les tables des jobs de production
Check list 12/13: Identifier les Jobs consommant les tables critiques

Ce script SQL (orienté Databricks Unity Catalog) alimente une table de gouvernance et de lignage sur 30 jours (L01_lineage_jobs), puis crée une vue (v_impact_tables_critiques) qui isole les flux et jobs touchant les tables sources critiques.

Alimentation du livrable : Requête SQL (alimentation Onglet 06_Lineage_&_Jobs_Prod et création de la vue v_impact_tables_critiques)
==============================================================================================================================================================================================*/

INSERT OVERWRITE prod_governance.registry.L01_lineage_jobs
SELECT current_date() AS snapshot_date,
       COALESCE(l.source_table_full_name, 'SOURCE_EXTERNE') AS source_table,
       COALESCE(l.target_table_full_name, 'EXPORT_EXTERNE') AS target_table,
       l.entity_type AS orchestration_type,
       l.entity_id AS job_id,
       COALESCE(j.name, 'Notebook Ad-Hoc') AS job_name,
       j.run_as_user_name AS run_as_identity,
       inv.criticality_level AS source_criticality,
       COUNT(*) AS runs_30d,
       MAX(l.event_time) AS last_run,
       CASE
         WHEN j.run_as_user_name LIKE 'user.%' AND l.target_table_full_name IS NULL THEN 'ANOMALIE (Export manuel PII/VIN)'
         WHEN j.run_as_user_name LIKE 'user.%' THEN 'ANOMALIE (Run As User Humain)'
         ELSE 'CONFORME'
       END AS job_compliance_status
FROM system.access.table_lineage l
LEFT JOIN system.lakeflow.jobs j
  ON l.entity_id = CAST(j.job_id AS STRING)
LEFT JOIN prod_governance.registry.L01_asset_inventory inv
  ON l.source_table_full_name = CONCAT(inv.catalog_name, '.', inv.schema_name, '.', inv.object_name)
WHERE l.event_date >= current_date() - INTERVAL 30 DAYS
  AND (l.source_table_full_name LIKE 'prod_%' OR l.target_table_full_name LIKE 'prod_%')
GROUP BY ALL;

CREATE OR REPLACE VIEW prod_governance.lineage.v_impact_tables_critiques AS
SELECT inv.catalog_name, inv.schema_name, inv.object_name, inv.criticality_level, inv.sensitivity_class,
       lj.job_id, lj.job_name, lj.run_as_identity, lj.target_table, lj.runs_30d
FROM prod_governance.registry.L01_asset_inventory inv
JOIN prod_governance.registry.L01_lineage_jobs lj
  ON CONCAT(inv.catalog_name, '.', inv.schema_name, '.', inv.object_name) = lj.source_table
WHERE inv.criticality_level = 'CRITIQUE';


/*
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
*/
