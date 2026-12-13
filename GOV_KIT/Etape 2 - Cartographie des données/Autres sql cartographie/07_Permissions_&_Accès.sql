/*======================================================================================================================================================================================================
                                            07_Permissions_&_Accès.sql: Audit des Permissions & Groupes Entra ID

                                    Source : system.information_schema.catalog_privileges & system.information_schema.schema_privileges & system.information_schema.table_privileges
Objectif : 
 Check list 11/13: Vérifier les permissions, groupes et les accès effectifs 

Cette requête SQL (typique de Databricks Unity Catalog) consolide en une seule table d'audit les privilèges (permissions) accordés sur les objets (CATALOG, SCHEMA, TABLE) appartenant 
à des catalogues dont le nom commence par prod_.

Préalable: Vérifier que les 3 workspaces interrogés appartiennent bien au même metastore Unity Catalog (uc-metastore-france-central) depuis le Console
Alimentation du livrable : Le résultat de cette requete permet de remplir manuellement l'onglet alimentation Onglet 07_Permissions_&_Accès (colonnes 
======================================================================================================================================================================================================*/

SELECT 'CATALOG' AS securable_type, catalog_name AS object_path, grantee, privilege_type, inherited_from
FROM system.information_schema.catalog_privileges WHERE catalog_name LIKE 'prod_%'
UNION ALL
SELECT 'SCHEMA', CONCAT(catalog_name, '.', schema_name), grantee, privilege_type, inherited_from
FROM system.information_schema.schema_privileges WHERE catalog_name LIKE 'prod_%'
UNION ALL
SELECT 'TABLE', CONCAT(table_catalog, '.', table_schema, '.', table_name), grantee, privilege_type, inherited_from
FROM system.information_schema.table_privileges WHERE table_catalog LIKE 'prod_%'
ORDER BY object_path, grantee;

--Rappel : UNION ALL en SQL ne respecte pas les noms de colonnes entre les requêtes : il associe les colonnes selon leur position (ordre), et le résultat final reprend les noms de colonnes du premier SELECT
