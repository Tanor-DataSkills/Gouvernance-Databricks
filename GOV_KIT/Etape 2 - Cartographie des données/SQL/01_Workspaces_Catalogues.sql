/*======================================================================================================================================================================================================
--                                                                   M02 : CATALOG INVENTORY
--                                                                  Source : SYSTEM.INFORMATION_SCHEMA.CATALOGS

Objectif : Cette requête SQL interroge Unity Catalog pour extraire un inventaire des catalogues disponibles dans l'environnement Databricks. Elle correspond à 
une brique typique de gouvernance des données (ici identifiée comme M02 : CATALOG INVENTORY), utilisée pour auditer la structure des espaces de données, la propriété et la documentation.
  
Alimentation du livrable : Remplit l'onglet 01_Workspaces_Catalogues (colonnes Environnement, Workspace Azure Databricks, Région Azure, Metastore Unity Catalog, Catalogue UC, Workspaces Autorisés 
 et Statut Rattachement) et nourrit les KPI de synthèse (00_Synthese_Executive)
======================================================================================================================================================================================================
Cas d'une entreprise qui use DEV TEST PROD environment

L'appel sur les api permettent:

1- Vérifier que le metastore est bien hébergé en francecentral (souveraineté / conformité UE-France) et d'identifier sa configuration globale.

   GET https://francecentral.azuredatabricks.net/api/2.1/unity-catalog/metastores/9f4c2a10-7b3e-4d8a-91c2-001122334455
   Authorization: Bearer <DATABRICKS_PAT_OR_ENTRA_TOKEN>

2- Interroge la liste des workspaces autorisés à monter et utiliser un catalogue spécifique (bindings). Par défaut, lorsqu'un catalogue est créé sans restriction de binding, 
il peut être visible dans tous les workspaces rattachés au metastore : un utilisateur ou un job sur ws-auto-dev pourrait alors voir ou requêter un catalogue prod_* s'il a les privilèges UC correspondants.

    GET https://francecentral.azuredatabricks.net/api/2.1/unity-catalog/workspace-bindings/prod_rd_qualite
    Authorization: Bearer <DATABRICKS_PAT_OR_ENTRA_TOKEN>

Si API renvoi     { "bindings": [] } ou inclut 100111222333444 (ws-auto-dev) sur un catalogue prod_*, cela signifie que le binding n'est pas restreint (ou qu'un workspace hors-prod est autorisé).
Dans votre livrable L01, cela doit être classé comme un écart de gouvernance dans 01_Workspaces_Catalogues et 08_Anomalies_Recommandations.
*/
-- Analyser la liaison entre Workspace et Catalogs
--GET /api/2.1/unity-catalog/metastores/{metastore_id}
--GET /api/2.1/unity-catalog/workspace-bindings/{catalog_name}    

--liste les catalogues visibles

SELECT
    CATALOG_NAME,
    CATALOG_OWNER,
    COMMENT,
    CREATED,
    LAST_ALTERED
FROM system.information_schema.catalogs
WHERE CATALOG_NAME <> '__databricks_internal' --exclut le catalogue technique interne géré par Databricks afin de ne conserver que les catalogues pertinents pour l'inventaire et la gouvernance.
ORDER BY CATALOG_NAME;*/
