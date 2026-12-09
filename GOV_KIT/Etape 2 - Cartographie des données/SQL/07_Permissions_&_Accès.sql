SELECT 'CATALOG' AS securable_type, catalog_name AS object_path, grantee, privilege_type, inherited_from
FROM system.information_schema.catalog_privileges WHERE catalog_name LIKE 'prod_%'
UNION ALL
SELECT 'SCHEMA', CONCAT(catalog_name, '.', schema_name), grantee, privilege_type, inherited_from
FROM system.information_schema.schema_privileges WHERE catalog_name LIKE 'prod_%'
UNION ALL
SELECT 'TABLE', CONCAT(table_catalog, '.', table_schema, '.', table_name), grantee, privilege_type, inherited_from
FROM system.information_schema.table_privileges WHERE table_catalog LIKE 'prod_%'
ORDER BY object_path, grantee;
