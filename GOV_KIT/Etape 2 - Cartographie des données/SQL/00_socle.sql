-- 00_socle.sql : catalogue de gouvernance, schémas, droits. Idempotent.
CREATE CATALOG IF NOT EXISTS prod_governance COMMENT 'Registres, audit, policies ABAC, sharing';
CREATE SCHEMA IF NOT EXISTS prod_governance.registry COMMENT 'Registres : DDL, rétention, contrats';
CREATE SCHEMA IF NOT EXISTS prod_governance.abac     COMMENT 'Fonctions de masque et de filtre';
CREATE SCHEMA IF NOT EXISTS prod_governance.audit    COMMENT 'Archive des audit logs';
CREATE SCHEMA IF NOT EXISTS prod_governance.lineage  COMMENT 'Vues de lineage et impact';
CREATE SCHEMA IF NOT EXISTS prod_governance.sharing  COMMENT 'Vues exposées via Delta Sharing';

GRANT USE CATALOG, USE SCHEMA, SELECT ON CATALOG prod_governance TO `GRP_DBX_STEWARDS_PROD`;
GRANT USE CATALOG, USE SCHEMA, SELECT ON SCHEMA prod_governance.audit TO `GRP_DBX_AUDITORS`;
GRANT USE CATALOG ON CATALOG prod_governance TO `GRP_DBX_AUDITORS`;
GRANT USE SCHEMA, EXECUTE ON SCHEMA prod_governance.abac TO `account users`;
GRANT USE CATALOG ON CATALOG prod_governance TO `account users`;
GRANT USE CATALOG, USE SCHEMA, SELECT, MODIFY, CREATE TABLE ON CATALOG prod_governance TO `GRP_DBX_SP_PIPELINES`;

-- Pré-requis hors SQL (admin compte) : activer les system schemas access, lakeflow, query, compute
-- via l'API "system schemas" du metastore.

-- 01_c01_tables_registre.sql : tables persistantes du livrable L01
CREATE TABLE IF NOT EXISTS prod_governance.registry.L01_asset_inventory (
    snapshot_date DATE,
    catalog_name STRING,
    schema_name STRING,
    object_name STRING,
    object_type STRING,
    data_format STRING,
    uc_owner STRING,
    business_owner STRING,
    description STRING,
    size_gb DOUBLE,
    estimated_rows BIGINT,
    last_altered TIMESTAMP,
    criticality_level STRING,
    sensitivity_class STRING,
    compliance_status STRING
) USING DELTA COMMENT 'Registre consolidé des actifs Unity Catalog (tables, vues, métriques)';

CREATE TABLE IF NOT EXISTS prod_governance.registry.L01_columns_catalog (
    snapshot_date DATE,
    catalog_name STRING,
    schema_name STRING,
    table_name STRING,
    ordinal_position INT,
    column_name STRING,
    full_data_type STRING,
    is_nullable STRING,
    column_comment STRING,
    regulatory_class STRING,
    target_abac_tag STRING
) USING DELTA COMMENT 'Dictionnaire exhaustif des colonnes, types et classifications PII/IATF';

CREATE TABLE IF NOT EXISTS prod_governance.registry.L01_lineage_jobs (
    snapshot_date DATE,
    source_table STRING,
    target_table STRING,
    orchestration_type STRING,
    job_id STRING,
    job_name STRING,
    run_as_identity STRING,
    source_criticality STRING,
    runs_30d BIGINT,
    last_run TIMESTAMP,
    job_compliance_status STRING
) USING DELTA COMMENT 'Cartographie des dépendances tables <-> jobs Lakeflow / Workflows';

CREATE TABLE IF NOT EXISTS prod_governance.registry.L01_anomalies_registre (
    anomaly_id STRING,
    severity STRING,
    governance_category STRING,
    impacted_asset STRING,
    gap_description STRING,
    regulatory_risk STRING,
    remediation_workstream STRING,
    action_owner STRING,
    status STRING
) USING DELTA COMMENT 'Suivi des écarts de gouvernance détectés lors de l audit C01';

CREATE TABLE IF NOT EXISTS prod_governance.registry.L01_plan_actions (
    action_id STRING,
    priority STRING,
    workstream STRING,
    linked_anomaly STRING,
    recommended_action STRING,
    sql_or_deliverable STRING,
    target_due_date STRING,
    status STRING
) USING DELTA COMMENT 'Plan d actions correctives issu de l audit C01';
