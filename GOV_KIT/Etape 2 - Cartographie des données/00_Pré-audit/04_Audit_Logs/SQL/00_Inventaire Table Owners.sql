--00_Inventaire Table Owners.sql
--Requête SQL 1 — Inventaire des tables et identification des propriétaires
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
 ORDER BY
     table_catalog,
     table_schema,
     table_name;
