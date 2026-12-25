 SELECT
     table_catalog,
     table_schema,
     table_name,
     grantee,
     privilege_type,
     grantor
 FROM system.information_schema.table_privileges
 WHERE grantee LIKE '%@%'
 ORDER BY
     grantee,
     table_catalog,
     table_schema,
     table_name;
