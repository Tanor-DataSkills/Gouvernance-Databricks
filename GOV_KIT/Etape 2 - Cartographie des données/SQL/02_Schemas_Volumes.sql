


SELECT s.catalog_name,
       s.schema_name,
       s.schema_owner,
       s.comment AS schema_description,
       v.volume_name,
       v.volume_type,
       v.storage_location,
       v.volume_owner
FROM system.information_schema.schemata s
LEFT JOIN system.information_schema.volumes v
  ON s.catalog_name = v.volume_catalog
 AND s.schema_name = v.volume_schema
WHERE s.catalog_name LIKE 'prod_%'
  AND s.schema_name != 'information_schema'
ORDER BY s.catalog_name, s.schema_name;





/*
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
ORDER BY 1, 2;*/
