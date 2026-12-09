/*======================================================================================================================================================================================================
                                            08_Parité_DEV_UAT_PROD: Analyse de Parité DEV / UAT / PROD

                                    Source : system.information_schema.tables & env_tables
Objectif : 
 Check list 13/13: Identifier les éventuelles incohérences DEV/UAT/PROD

Cette requête SQL (Databricks Unity Catalog) identifie les tables ou vues qui sont absentes d'au moins un environnement (dev, uat ou prod) pour un périmètre métier donné, en comparant 
des catalogues nommés selon la convention <env>_<domaine> (par exemple dev_sales, uat_sales, prod_sales).

Préalable: Vérifier que les 3 workspaces interrogés appartiennent bien au même metastore Unity Catalog (uc-metastore-france-central) depuis le Console
Alimentation du livrable : alimentation Onglet 08_Parité_DEV_UAT_PROD
======================================================================================================================================================================================================*/

WITH env_tables AS (
  SELECT regexp_replace(table_catalog, '^(dev|uat|prod)_', '') AS domain_name,  --Retirer le préfixe d'environnement (dev_, uat_ ou prod_) pour regrouper sous un même domain_name des catalogues équivalents entre environnements (ex. dev_sales et prod_sales deviennent tous deux sales)
         table_schema,
         table_name,
  
  --MAX(...) : fonction d'agrégation nécessaire car la requête fait un GROUP BY. Comme il y a au maximum une valeur non nulle par environnement (ou plusieurs identiques),
  --MAX() "récupère" la valeur non NULL et ignore les NULL.
  --SQL applique MAX() sur la liste ('MANAGED', NULL, NULL). En SQL, les fonctions d'agrégation comme MAX ignorent les NULL : le résultat final pour in_dev est donc 'MANAGED'.
  
         MAX(CASE WHEN table_catalog LIKE 'dev_%'  THEN table_type END) AS in_dev, -- Si table_catalog commence par dev on a une valeur pour table_type et null pour les table_catalog (uat et prod)
         MAX(CASE WHEN table_catalog LIKE 'uat_%'  THEN table_type END) AS in_uat,
         MAX(CASE WHEN table_catalog LIKE 'prod_%' THEN table_type END) AS in_prod
  FROM system.information_schema.tables
  WHERE table_schema != 'information_schema'
    AND table_catalog NOT LIKE '%governance%'
  GROUP BY 1, 2, 3
)
SELECT * FROM env_tables
WHERE in_dev IS NULL OR in_uat IS NULL OR in_prod IS NULL
ORDER BY domain_name, table_schema;
