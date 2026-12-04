-- 01_table_definitions.sql : registre des définitions + KPI de couverture
CREATE TABLE IF NOT EXISTS prod_governance.registry.table_definitions_snapshot (
  snapshot_date DATE, table_fqn STRING, ddl STRING, columns_hash STRING,
  table_comment STRING, owner STRING, tags MAP<STRING,STRING>
) PARTITIONED BY (snapshot_date);

CREATE OR REPLACE VIEW prod_governance.registry.v_columns_prod AS
SELECT table_catalog, table_schema, table_name, column_name, ordinal_position, data_type, is_nullable, comment
FROM system.information_schema.columns
WHERE table_catalog LIKE 'prod\\_%' AND table_schema <> 'information_schema';

-- Dérive : tables dont le hash de colonnes a changé entre les deux derniers snapshots
CREATE OR REPLACE VIEW prod_governance.registry.v_ddl_drift AS
WITH ranked AS (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY table_fqn ORDER BY snapshot_date DESC) rn
  FROM prod_governance.registry.table_definitions_snapshot
)
SELECT a.table_fqn, b.snapshot_date AS date_precedente, a.snapshot_date AS date_courante,
       b.columns_hash AS hash_avant, a.columns_hash AS hash_apres
FROM ranked a JOIN ranked b ON a.table_fqn = b.table_fqn AND a.rn = 1 AND b.rn = 2
WHERE a.columns_hash <> b.columns_hash;

-- KPI : couverture documentaire par catalogue
CREATE OR REPLACE VIEW prod_governance.registry.v_kpi_documentation AS
SELECT table_catalog, COUNT(*) AS nb_tables,
       ROUND(100*AVG(CASE WHEN comment IS NOT NULL AND comment <> '' THEN 1 ELSE 0 END),1) AS pct_tables_documentees
FROM system.information_schema.tables
WHERE table_catalog LIKE 'prod\\_%' AND table_schema <> 'information_schema'
GROUP BY table_catalog;

-- KPI : colonnes sans commentaire
CREATE OR REPLACE VIEW prod_governance.registry.v_colonnes_sans_commentaire AS
SELECT table_catalog, table_schema, table_name, column_name
FROM system.information_schema.columns
WHERE table_catalog LIKE 'prod\\_%' AND table_schema <> 'information_schema'
  AND (comment IS NULL OR comment = '');

-- KPI : tables sans tag retention_class
CREATE OR REPLACE VIEW prod_governance.registry.v_tables_sans_retention AS
SELECT t.table_catalog, t.table_schema, t.table_name
FROM system.information_schema.tables t
LEFT JOIN system.information_schema.table_tags g
  ON g.catalog_name = t.table_catalog AND g.schema_name = t.table_schema
 AND g.table_name = t.table_name AND g.tag_name = 'retention_class'
WHERE t.table_catalog LIKE 'prod\\_%' AND t.table_schema <> 'information_schema'
  AND t.table_type IN ('MANAGED','EXTERNAL') AND g.tag_name IS NULL;
