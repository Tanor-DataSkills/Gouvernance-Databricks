-- 04_lineage.sql : lineage amont/aval, colonne, impact, consommateurs orphelins
-- Paramètre : remplacer la table cible.

-- 1. Amont d'une table (90 j)
SELECT DISTINCT source_table_full_name, target_table_full_name, entity_type, entity_id
FROM system.access.table_lineage
WHERE target_table_full_name = 'prod_manufacturing.gold_oee.oee_journalier'
  AND event_time >= current_date() - INTERVAL 90 DAYS;

-- 2. Lineage colonne
SELECT DISTINCT source_table_full_name, source_column_name, target_column_name
FROM system.access.column_lineage
WHERE target_table_full_name = 'prod_manufacturing.gold_oee.oee_journalier' AND target_column_name = 'oee';

-- 3. Analyse d'impact récursive (aval, 6 niveaux)
WITH RECURSIVE downstream(tbl, lvl) AS (
  SELECT 'prod_rd_qualite.gold_tracabilite_pieces.pieces_securite_lot', 0
  UNION ALL
  SELECT DISTINCT l.target_table_full_name, d.lvl + 1
  FROM system.access.table_lineage l JOIN downstream d ON l.source_table_full_name = d.tbl
  WHERE l.target_table_full_name IS NOT NULL AND d.lvl < 6
)
SELECT DISTINCT tbl, lvl FROM downstream ORDER BY lvl;

-- 4. Consommateurs orphelins : tables prod sans lecture depuis 180 jours
CREATE OR REPLACE VIEW prod_governance.lineage.v_tables_non_lues_180j AS
SELECT t.table_catalog || '.' || t.table_schema || '.' || t.table_name AS table_fqn
FROM system.information_schema.tables t
LEFT JOIN (
  SELECT DISTINCT source_table_full_name AS fqn
  FROM system.access.table_lineage WHERE event_time >= current_date() - INTERVAL 180 DAYS
) l ON l.fqn = t.table_catalog || '.' || t.table_schema || '.' || t.table_name
WHERE t.table_catalog LIKE 'prod\\_%' AND t.table_schema <> 'information_schema' AND l.fqn IS NULL;

-- 5. Propagation PII : tables aval d'une table contenant une colonne taguée pii (à contrôler par jobs/tag_propagation_check.py)
CREATE OR REPLACE VIEW prod_governance.lineage.v_pii_sources AS
SELECT DISTINCT catalog_name || '.' || schema_name || '.' || table_name AS table_fqn, column_name, tag_value
FROM system.information_schema.column_tags WHERE tag_name = 'pii';
