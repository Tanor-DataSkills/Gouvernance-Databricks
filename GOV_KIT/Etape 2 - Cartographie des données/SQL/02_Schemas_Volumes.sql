SELECT
  t.table_catalog,
  t.table_schema,
  COUNT(t.table_name) AS nb_objets,
  SUM(s.row_count) AS total_lignes,
  ROUND(SUM(s.byte_size) / 1e9, 2) AS volume_gb,
  MAX(t.last_altered) AS derniere_maj
FROM system.information_schema.tables t
LEFT JOIN system.information_schema.table_storage_properties s
  USING (table_catalog, table_schema, table_name)
WHERE t.table_catalog LIKE 'prod_%'
GROUP BY 1, 2
ORDER BY 1, 2;
