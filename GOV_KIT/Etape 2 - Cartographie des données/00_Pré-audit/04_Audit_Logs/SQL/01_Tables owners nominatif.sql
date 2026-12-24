--01_Tables owners nominatif.sql
-- Les tables avec owners ayant un email
--Requête SQL 2 — Identification des tables appartenant à des utilisateurs nominatifs

 SELECT
     table_catalog,
     table_schema,
     table_name,
     table_type,
     table_owner,
     created_by,
     last_altered,
     last_altered_by
 FROM system.information_schema.tables
 WHERE
     table_owner LIKE '%@%'
 ORDER BY
     table_owner,
     table_catalog,
     table_schema;
