-- 03_vues_export_c01.sql : vues consolidées avec LEFT JOIN vers les référentiels humains

CREATE OR REPLACE VIEW prod_governance.registry.v_synthese_domaine_c01 AS
WITH cat_owners AS (
    SELECT catalog_name,
           MAX(business_domain)   AS business_domain,
           MAX(data_owner_name)   AS data_owner_name,
           MAX(data_owner_role)   AS data_owner_role,
           MAX(validation_status) AS validation_status,
           MAX(validation_date)   AS validation_date
    FROM prod_governance.registry.ref_data_owners
    WHERE schema_name IS NULL AND table_name IS NULL
    GROUP BY catalog_name
),
inv_stats AS (
    SELECT catalog_name,
           COUNT(DISTINCT schema_name) AS nb_schemas,
           COUNT(*) AS nb_tables_vues,
           SUM(CASE WHEN criticality_level LIKE 'CRITIQUE%' THEN 1 ELSE 0 END) AS nb_tables_critiques
    FROM prod_governance.registry.L01_asset_inventory
    GROUP BY catalog_name
),
anom_stats AS (
    SELECT CASE
             WHEN impacted_asset LIKE '%prod_manufacturing%' OR impacted_asset LIKE '%ws-auto-uat%' THEN 'prod_manufacturing'
             WHEN impacted_asset LIKE '%prod_supply_chain%'  THEN 'prod_supply_chain'
             WHEN impacted_asset LIKE '%prod_rd_qualite%'    THEN 'prod_rd_qualite'
             WHEN impacted_asset LIKE '%prod_governance%'    THEN 'prod_governance'
             ELSE 'AUTRE'
           END AS catalog_name,
           COUNT(*) AS nb_anomalies_ouvertes
    FROM prod_governance.registry.ref_anomalies_registre
    WHERE status != 'CLOS'
    GROUP BY 1
)
SELECT COALESCE(co.business_domain, inv.catalog_name) AS domaine_metier,
       inv.catalog_name AS catalogue_uc,
       COALESCE(inv.nb_schemas, 0) AS nb_schemas,
       COALESCE(inv.nb_tables_vues, 0) AS nb_tables_vues,
       COALESCE(inv.nb_tables_critiques, 0) AS nb_tables_critiques,
       COALESCE(an.nb_anomalies_ouvertes, 0) AS nb_anomalies_ouvertes,
       COALESCE(co.data_owner_name, 'NON DÉCLARÉ') AS data_owner_metier,
       COALESCE(co.data_owner_role, '') AS role_data_owner,
       COALESCE(co.validation_status, 'EN_ATTENTE_VALIDATION') AS statut_validation_c01,
       co.validation_date AS date_validation
FROM inv_stats inv
LEFT JOIN cat_owners co
  ON inv.catalog_name = co.catalog_name
LEFT JOIN anom_stats an
  ON inv.catalog_name = an.catalog_name
ORDER BY inv.catalog_name;

CREATE OR REPLACE VIEW prod_governance.registry.v_anomalies_et_actions_c01 AS
SELECT ra.anomaly_id,
       ra.severity,
       ra.governance_category,
       ra.impacted_asset,
       ra.gap_description,
       ra.regulatory_risk,
       ra.remediation_workstream,
       ra.action_owner AS anomaly_owner,
       ra.status AS anomaly_status,
       ra.analyst_notes,
       rpa.action_id,
       rpa.priority AS action_priority,
       rpa.recommended_action,
       rpa.sql_or_deliverable,
       rpa.target_due_date,
       rpa.status AS action_status
FROM prod_governance.registry.ref_anomalies_registre ra
LEFT JOIN prod_governance.registry.ref_plan_actions rpa
  ON ra.anomaly_id = rpa.linked_anomaly_id
ORDER BY
  CASE ra.severity WHEN 'CRITIQUE' THEN 1 WHEN 'HAUTE' THEN 2 WHEN 'MOYENNE' THEN 3 ELSE 4 END,
  ra.anomaly_id,
  rpa.action_id;

CREATE OR REPLACE VIEW prod_governance.lineage.v_impact_tables_critiques AS
SELECT inv.catalog_name,
       inv.schema_name,
       inv.object_name,
       inv.business_owner,
       inv.criticality_level,
       inv.sensitivity_class,
       lj.job_id,
       lj.job_name,
       lj.run_as_identity,
       lj.target_table,
       lj.runs_30d
FROM prod_governance.registry.L01_asset_inventory inv
LEFT JOIN prod_governance.registry.L01_lineage_jobs lj
  ON CONCAT(inv.catalog_name, '.', inv.schema_name, '.', inv.object_name) = lj.source_table
WHERE inv.criticality_level = 'CRITIQUE';
