                                 --Inventaire patrimoine & Data Owners
-- 02_inventaire_patrimoine_c01.sql : extraction technique + LEFT JOIN référentiels humains
--Ordre d'exécution : 3/5
-- 1. Workspaces & Catalog Bindings (LEFT JOIN ref_workspaces)
SELECT c.catalog_name,
       c.catalog_owner,
       COALESCE(c.comment, '') AS catalog_description,
       b.workspace_id,
       COALESCE(rw.workspace_name, CONCAT('UNKNOWN_WS_', CAST(b.workspace_id AS STRING))) AS workspace_name,
       COALESCE(rw.environment, 'NON_REFERENCÉ') AS environment,
       COALESCE(rw.metastore_region, 'France Central') AS metastore_region,
       b.binding_type,
       rw.expected_binding_policy,
       CASE
         WHEN c.catalog_name LIKE 'prod_%'
          AND c.catalog_name != 'prod_governance'
          AND rw.environment = 'UAT' THEN 'ANOMALIE_BINDING_PROD_SUR_UAT'
         ELSE 'CONFORME'
       END AS binding_check_status
FROM system.information_schema.catalogs c
LEFT JOIN system.information_schema.catalog_workspace_bindings b
  ON c.catalog_name = b.catalog_name
LEFT JOIN prod_governance.registry.ref_workspaces rw
  ON b.workspace_id = rw.workspace_id
WHERE c.catalog_name NOT IN ('system', 'samples', 'hive_metastore')
ORDER BY c.catalog_name, workspace_name;

-- 2. Schémas & Volumes (LEFT JOIN ref_data_owners)
SELECT s.catalog_name,
       s.schema_name,
       CASE
         WHEN s.schema_name LIKE 'bronze_%' THEN 'Bronze (Brut)'
         WHEN s.schema_name LIKE 'silver_%' THEN 'Silver (Nettoyé)'
         WHEN s.schema_name LIKE 'gold_%'   THEN 'Gold (Agrégé)'
         ELSE 'Gouvernance'
       END AS medallion_layer,
       s.schema_owner,
       COALESCE(rdo.data_owner_name, 'NON DÉCLARÉ') AS schema_business_owner,
       COALESCE(s.comment, '') AS schema_description,
       v.volume_name,
       v.volume_type,
       v.storage_location
FROM system.information_schema.schemata s
LEFT JOIN system.information_schema.volumes v
  ON s.catalog_name = v.volume_catalog
 AND s.schema_name = v.volume_schema
LEFT JOIN prod_governance.registry.ref_data_owners rdo
  ON s.catalog_name = rdo.catalog_name
 AND (rdo.schema_name = s.schema_name OR rdo.schema_name IS NULL)
 AND rdo.table_name IS NULL
WHERE s.catalog_name LIKE 'prod_%'
  AND s.schema_name != 'information_schema'
ORDER BY s.catalog_name, s.schema_name;

-- 3. Tables & Vues + résolution Data Owner par LEFT JOIN ref_data_owners
CREATE TABLE IF NOT EXISTS prod_governance.registry.L01_asset_inventory (
    snapshot_date DATE,
    catalog_name STRING,
    schema_name STRING,
    object_name STRING,
    object_type STRING,
    data_format STRING,
    uc_owner STRING,
    business_owner STRING,
    regulatory_scope STRING,
    validation_status STRING,
    description STRING,
    size_gb DOUBLE,
    estimated_rows BIGINT,
    last_altered TIMESTAMP,
    criticality_level STRING,
    sensitivity_class STRING,
    compliance_status STRING
) USING DELTA COMMENT 'Registre consolidé des actifs Unity Catalog (tables, vues, métriques)';

WITH resolved_owners AS (
    SELECT t.table_catalog,
           t.table_schema,
           t.table_name,
           COALESCE(
               MAX(CASE WHEN r.table_name  = t.table_name  AND r.schema_name = t.table_schema THEN r.data_owner_name END),
               MAX(CASE WHEN r.table_name IS NULL           AND r.schema_name = t.table_schema THEN r.data_owner_name END),
               MAX(CASE WHEN r.table_name IS NULL           AND r.schema_name IS NULL          THEN r.data_owner_name END),
               'NON DÉCLARÉ'
           ) AS business_owner,
           COALESCE(
               MAX(CASE WHEN r.table_name  = t.table_name  AND r.schema_name = t.table_schema THEN r.regulatory_scope END),
               MAX(CASE WHEN r.table_name IS NULL           AND r.schema_name = t.table_schema THEN r.regulatory_scope END),
               MAX(CASE WHEN r.table_name IS NULL           AND r.schema_name IS NULL          THEN r.regulatory_scope END),
               'À QUALIFIER'
           ) AS regulatory_scope,
           COALESCE(
               MAX(CASE WHEN r.table_name  = t.table_name  AND r.schema_name = t.table_schema THEN r.validation_status END),
               MAX(CASE WHEN r.table_name IS NULL           AND r.schema_name = t.table_schema THEN r.validation_status END),
               MAX(CASE WHEN r.table_name IS NULL           AND r.schema_name IS NULL          THEN r.validation_status END),
               'EN_ATTENTE_VALIDATION'
           ) AS validation_status
    FROM system.information_schema.tables t
    LEFT JOIN prod_governance.registry.ref_data_owners r
      ON t.table_catalog = r.catalog_name
    WHERE t.table_catalog LIKE 'prod_%'
      AND t.table_schema != 'information_schema'
    GROUP BY t.table_catalog, t.table_schema, t.table_name
)
INSERT OVERWRITE prod_governance.registry.L01_asset_inventory
SELECT current_date() AS snapshot_date,
       t.table_catalog,
       t.table_schema,
       t.table_name,
       t.table_type,
       t.data_source_format,
       t.table_owner,
       ro.business_owner,
       ro.regulatory_scope,
       ro.validation_status,
       COALESCE(t.comment, '') AS description,
       CAST(0.0 AS DOUBLE) AS size_gb,
       CAST(0 AS BIGINT) AS estimated_rows,
       t.last_altered,
       CASE
         WHEN t.table_name RLIKE '(badges|contacts|telemetry_vehicules|genealogie|homologation|essais|dimensionnel|non_conformites)' THEN 'CRITIQUE'
         WHEN t.table_schema LIKE 'gold_%' OR t.table_catalog = 'prod_governance' THEN 'HAUTE'
         ELSE 'MOYENNE'
       END AS criticality_level,
       CASE
         WHEN t.table_name RLIKE '(badges|contacts|telemetry_vehicules|genealogie)' THEN 'PII / RGPD'
         WHEN t.table_catalog = 'prod_rd_qualite' THEN 'Secret Industriel'
         ELSE 'Interne'
       END AS sensitivity_class,
       CASE
         WHEN COALESCE(t.comment, '') = '' OR ro.business_owner = 'NON DÉCLARÉ' OR t.table_owner LIKE 'user.%' OR t.table_owner LIKE 'sp-%' OR t.data_source_format = 'PARQUET' THEN 'ANOMALIE'
         ELSE 'CONFORME'
       END AS compliance_status
FROM system.information_schema.tables t
LEFT JOIN resolved_owners ro
  ON t.table_catalog = ro.table_catalog
 AND t.table_schema  = ro.table_schema
 AND t.table_name    = ro.table_name
WHERE t.table_catalog LIKE 'prod_%'
  AND t.table_schema != 'information_schema';

-- 4. Colonnes & pré-classification ABAC
SELECT c.table_catalog,
       c.table_schema,
       c.table_name,
       c.ordinal_position,
       c.column_name,
       c.full_data_type,
       c.is_nullable,
       COALESCE(c.comment, '') AS column_comment,
       CASE
         WHEN c.column_name RLIKE '(matricule|nom_prenom|email|telephone|vin|gps)' THEN 'PII_DIRECT (RGPD)'
         WHEN c.column_name RLIKE 'iban' THEN 'FINANCE_SENSIBLE'
         WHEN c.column_name RLIKE '(numero_serie|lot_matiere|cote_mesuree|pression_freinage|date_fabrication)' THEN 'IATF_16949_SECURITE'
         WHEN c.column_name = 'code_usine' THEN 'RLS_SITE (Sécurité)'
         ELSE 'Standard'
       END AS regulatory_class
FROM system.information_schema.columns c
WHERE c.table_catalog IN ('prod_manufacturing', 'prod_supply_chain', 'prod_rd_qualite')
  AND c.table_schema != 'information_schema'
ORDER BY c.table_catalog, c.table_schema, c.table_name, c.ordinal_position;
