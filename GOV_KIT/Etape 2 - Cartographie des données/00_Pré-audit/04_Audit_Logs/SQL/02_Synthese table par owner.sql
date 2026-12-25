--02_Synthese table par owner.sql
--Requête SQL 3 — Synthèse des tables par propriétaire
SELECT
     table_owner,
     COUNT(*) AS nombre_tables
 FROM system.information_schema.tables
 GROUP BY table_owner
 ORDER BY nombre_tables DESC;
