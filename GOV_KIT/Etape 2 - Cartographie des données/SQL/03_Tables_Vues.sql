/*=============================================================================================================================================================================================================================
                                                                 Tables, Vues, Propriétaires, Descriptions, Volumes et Criticité
Check list 4b, 6, 7, 8 & 9 

Objectif : Cette requête est un classique pour construire un inventaire exhaustif des objets tabulaires (tables et vues) accessibles à l'utilisateur ou au service principal exécutant la requête à travers les catalogues.

Usage en gouvernance Databricks : Elle permet notamment de distinguer : MANAGED TABLE / EXTERNAL TABLE / VIEW / MATERIALIZED VIEW ou autres types exposés par l'environnement.

Il faudra conserver les valeurs réelles retournées par Databricks plutôt que supposer une liste exhaustive de types.

ie: v_monthly_revenue et tmp_churn_test sans COMMENT : deux candidats typiques pour une règle de conformité demandant une description métier obligatoire en zone gold ou un nettoyage des objets de test anciens en sandbox.

Écart CREATED vs LAST_ALTERED sur tmp_churn_test : l'objet n'a plus été modifié depuis juin 2025, ce qui signale un probable artefact d'expérimentation à archiver ou supprimer.
======================================================================================================================================================================================================*/


SELECT
  table_catalog,
  table_schema,
  table_name,
  table_type,
  table_owner,
  comment,
  created,
  last_altered
FROM system.information_schema.tables
WHERE table_catalog IN ('prod_manufacturing', 'prod_supply_chain', 'prod_rd_qualite') --On peut filtrer sur TABLE_CATALOG <> '__databricks_internal'
ORDER BY table_catalog, table_schema, table_name;
