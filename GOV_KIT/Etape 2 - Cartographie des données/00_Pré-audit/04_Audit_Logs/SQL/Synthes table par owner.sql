 SELECT
     table_owner,
     COUNT(*) AS nombre_tables
 FROM system.information_schema.tables
 GROUP BY table_owner
 ORDER BY nombre_tables DESC;
