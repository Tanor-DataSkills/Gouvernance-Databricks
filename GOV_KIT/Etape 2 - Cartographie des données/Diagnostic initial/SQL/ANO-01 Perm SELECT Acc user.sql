--Toutes les tables de prod victimes de l'anomalie ANO-01 — Permission SELECT sur le groupe account users
--Objectif: Identification rapide des tables avec ANO-01 — Permission SELECT sur le groupe account users et remplir les valeurs initiales de prod_governance.registry.ref_anomalies_registre dans 00_socle.sql
--Exemple de requête SQL de contrôle général : Attention à bien renseigner le catalog_name
-- Avant 00_socle.sql
-- Ordre exec: 1/6 après 00_Prealable.sql

SELECT
         catalog_name,
         schema_name,
         table_name,
         grantee,
         privilege_type,
         inherited_from
     FROM system.information_schema.table_privileges
     WHERE LOWER(grantee) = 'account users'
       AND privilege_type = 'SELECT'
       AND catalog_name LIKE 'prod%'
     ORDER BY
         catalog_name,
         schema_name,
         table_name;
