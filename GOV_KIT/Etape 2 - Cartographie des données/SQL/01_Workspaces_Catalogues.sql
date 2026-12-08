/*======================================================================================================================================================================================================
  Check list 1 & 2/13                                           Workspaces, Metastore et Workspace Bindings

                                                  Source : system.information_schema.catalogs & system.information_schema.catalog_workspace_bindings
Objectif : 
 Check list 1/13: Lister les trois workspaces et vérifier leur rattachement au metastore 
 Check list 2/13: Inventorier les catalogues et leurs bindings workspace

Préalable: Vérifier que les 3 workspaces interrogés appartiennent bien au même metastore Unity Catalog (uc-metastore-france-central) depuis le Console
Alimentation du livrable : Le résultat de cette requete permet de remplir manuellement l'onglet 02_Workspaces_Catalogues (colonnes Environnement, Workspace Azure Databricks, Région Azure, Metastore Unity Catalog, Catalogue UC, Workspaces Autorisés 
 et Statut Rattachement) et nourrit les KPI de synthèse (00_Synthese_Executive)
======================================================================================================================================================================================================
Cas d'une entreprise qui use DEV TEST PROD environment

1-Lister les trois workspaces et vérifier leur rattachement au metastore 

L'appel sur les api permettent:

A- Vérifier que le metastore est bien hébergé en francecentral (souveraineté / conformité UE-France) et d'identifier sa configuration globale.
--GET /api/2.1/unity-catalog/metastores/{metastore_id}
i.e:
   GET https://francecentral.azuredatabricks.net/api/2.1/unity-catalog/metastores/9f4c2a10-7b3e-4d8a-91c2-001122334455
   Authorization: Bearer <DATABRICKS_PAT_OR_ENTRA_TOKEN>

B- Vérifier que les workspaces interrogés appartiennent bien au même metastore Unity Catalog (uc-metastore-france-central)
Depuis  Account console Catalog -> Metastores -> uc-metastore-france-central -> Workspaces

2- Inventorier les catalogues et leurs bindings workspace( 2 possibilités):

A- Utiliser l' API GET /api/2.1/unity-catalog/workspace-bindings/{catalog_name}

Par défaut, lorsqu'un catalogue est créé sans restriction de binding, 
il peut être visible dans tous les workspaces rattachés au metastore : un utilisateur ou un job sur ws-auto-dev pourrait alors voir ou requêter un catalogue prod_* s'il a les privilèges UC correspondants.

i.e:
    GET https://francecentral.azuredatabricks.net/api/2.1/unity-catalog/workspace-bindings/prod_rd_qualite
    Authorization: Bearer <DATABRICKS_PAT_OR_ENTRA_TOKEN>

Si API renvoi     { "bindings": [] } ou inclut 100111222333444 (ws-auto-dev) sur un catalogue prod_*, cela signifie que le binding n'est pas restreint (ou qu'un workspace hors-prod est autorisé).
Dans votre livrable L01, cela doit être classé comme un écart de gouvernance dans 01_Workspaces_Catalogues et 08_Anomalies_Recommandations.
B-jointure à gauche entre system.information_schema.catalogs et system.information_schema.catalog_workspace_bindings

*/

SELECT c.catalog_name,
       c.catalog_owner,
       c.comment AS description,
       b.workspace_id,
       CASE b.workspace_id
         WHEN 1001001 THEN 'ws-auto-dev'  -- les workspace_name sont récupérés depuis Account console Catalog -> Metastores -> uc-metastore-france-central -> Workspaces
         WHEN 1002002 THEN 'ws-auto-uat'
         WHEN 1003003 THEN 'ws-auto-prod'
       END AS workspace_name,
       b.binding_type,
       c.created_at
FROM system.information_schema.catalogs c
LEFT JOIN system.information_schema.catalog_workspace_bindings b
  ON c.catalog_name = b.catalog_name
WHERE c.catalog_name NOT IN ('system', 'samples', 'hive_metastore')   -- On peut aussi appliquer un filtre WHERE c.catalog_name <> '__databricks_internal'
ORDER BY c.catalog_name, workspace_name;



--liste les catalogues visibles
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
