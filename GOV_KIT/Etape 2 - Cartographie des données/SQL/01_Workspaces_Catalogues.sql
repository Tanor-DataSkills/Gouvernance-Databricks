--Objectif: Alimentation du livrable : Remplit l'onglet 01_Workspaces_Catalogues (colonnes Environnement, Workspace Azure Databricks, Région Azure, Metastore Unity Catalog, Catalogue UC, Workspaces Autorisés 
 -- et Statut Rattachement) et nourrit les KPI de synthèse (00_Synthese_Executive).

--GET /api/2.1/unity-catalog/metastores/{metastore_id}
--GET /api/2.1/unity-catalog/workspace-bindings/{catalog_name}

--liste les catalogues visibles

SELECT DISTINCT catalog_name
FROM system.information_schema.catalogs
ORDER BY catalog_name;
