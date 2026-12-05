/*======================================================================================================================================================================================================
--                                                                   M02 : CATALOG INVENTORY
--                                                                  Source : SYSTEM.INFORMATION_SCHEMA.CATALOGS

Objectif : Cette requête SQL interroge Unity Catalog pour extraire un inventaire des catalogues disponibles dans l'environnement Databricks. Elle correspond à 
une brique typique de gouvernance des données (ici identifiée comme M02 : CATALOG INVENTORY), utilisée pour auditer la structure des espaces de données, la propriété et la documentation.
  
Alimentation du livrable : Remplit l'onglet 01_Workspaces_Catalogues (colonnes Environnement, Workspace Azure Databricks, Région Azure, Metastore Unity Catalog, Catalogue UC, Workspaces Autorisés 
 et Statut Rattachement) et nourrit les KPI de synthèse (00_Synthese_Executive)
======================================================================================================================================================================================================

*/

--GET /api/2.1/unity-catalog/metastores/{metastore_id}
--GET /api/2.1/unity-catalog/workspace-bindings/{catalog_name}

--liste les catalogues visibles

SELECT DISTINCT catalog_name
FROM system.information_schema.catalogs
ORDER BY catalog_name;


/*
SELECT
    CATALOG_NAME,
    CATALOG_OWNER,
    COMMENT,
    CREATED,
    LAST_ALTERED
FROM system.information_schema.catalogs
WHERE CATALOG_NAME <> '__databricks_internal' --exclut le catalogue technique interne géré par Databricks afin de ne conserver que les catalogues pertinents pour l'inventaire et la gouvernance.
ORDER BY CATALOG_NAME;*/
