/*======================================================================================================================================================================================================
                                                  03_Schemas_&_Volumes: Schémas et Volumes Unity Catalog

                                                  Source : system.information_schema.schemata & system.information_schema.volumes
Objectif : 
 Check list 3/13: Lister les schemas de chaque catalogue
 Check list 4a/13: Extraire les volumes

Préalable: Vérifier que les 3 workspaces interrogés appartiennent bien au même metastore Unity Catalog (uc-metastore-france-central) depuis le Console
Alimentation du livrable : Le résultat de cette requete permet de remplir manuellement l'onglet 03_Schemas_&_Volumes (colonnes ) et nourrit les KPI de synthèse (00_Synthese_Executive)
======================================================================================================================================================================================================*/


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
