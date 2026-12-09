/*=============================================================================================================================================================================================================================
                                                                 Tables, Vues, Propriétaires, Descriptions, Volumes et Criticité
                                                             Source : system.information_schema.tables

Objectif : 
Check list 4b/13: Extraire les tables, vues et volumes
Check list 6/13:Extraire les colonnes et types de données
Check list 7/13:Identifier les propriétaires des actifs
Check list 8 & 9/13: Identifier les tables sans description & Identifier les tables sans propriétaire métier déclaré & Identifier les tables sensibles et critiques

Cette requête est un classique pour construire un inventaire exhaustif des objets tabulaires (tables et vues) accessibles à l'utilisateur ou au service principal exécutant la requête à travers les catalogues.

Usage en gouvernance Databricks : Elle permet notamment de distinguer : MANAGED TABLE / EXTERNAL TABLE / VIEW / MATERIALIZED VIEW ou autres types exposés par l'environnement.

Il faudra conserver les valeurs réelles retournées par Databricks plutôt que supposer une liste exhaustive de types.

ie: v_monthly_revenue et tmp_churn_test sans COMMENT : deux candidats typiques pour une règle de conformité demandant une description métier obligatoire en zone gold ou un nettoyage des objets de test anciens en sandbox.

Écart CREATED vs LAST_ALTERED sur tmp_churn_test : l'objet n'a plus été modifié depuis juin 2025, ce qui signale un probable artefact d'expérimentation à archiver ou supprimer.
======================================================================================================================================================================================================*/

INSERT OVERWRITE prod_governance.registry.L01_asset_inventory
SELECT current_date() AS snapshot_date,
       t.table_catalog,
       t.table_schema,
       t.table_name,
       t.table_type,
       t.data_source_format,
       t.table_owner,
       CASE
         WHEN t.table_catalog = 'prod_manufacturing' AND t.table_name NOT IN ('raw_operator_badges','non_conformites_ligne') THEN 'L. Moreau (Indus)'
         WHEN t.table_catalog = 'prod_supply_chain' AND t.table_name != 'raw_supplier_contacts' THEN 'C. Lefèvre (Supply)'
         WHEN t.table_catalog = 'prod_rd_qualite' AND t.table_name != 'raw_telemetry_vehicules_test' THEN 'H. Delacroix (Qualité/R&D)'
         WHEN t.table_catalog = 'prod_governance' THEN 'CDO / Gouvernance'
         ELSE 'NON DÉCLARÉ'
       END AS business_owner, -- colonne optionnelle
       COALESCE(t.comment, '') AS description,
       0.0 AS size_gb, -- Enrichi via boucle PySpark DESCRIBE DETAIL (sizeInBytes / 1073741824)
       0 AS estimated_rows, -- Enrichi via statistiques Delta Log
       t.last_altered,
       CASE
         WHEN t.table_name RLIKE '(badges|contacts|telemetry_vehicules|genealogie|homologation|essais|dimensionnel|non_conformites)' THEN 'CRITIQUE'
         WHEN t.table_schema LIKE 'gold_%' OR t.table_catalog = 'prod_governance' THEN 'HAUTE'
         ELSE 'MOYENNE'
       END AS criticality_level,
       CASE
         WHEN t.table_name RLIKE '(badges|contacts|telemetry_vehicules|genealogie)' THEN 'PII / RGPD'
         WHEN t.table_catalog = 'prod_rd_qualite' THEN 'Secret Industriel'
         ELSE 'Interne'
       END AS sensitivity_class,
       CASE
         WHEN COALESCE(t.comment, '') = '' OR t.table_owner LIKE 'user.%' OR t.table_owner LIKE 'sp-%' OR t.data_source_format = 'PARQUET' THEN 'ANOMALIE'
         ELSE 'CONFORME'
       END AS compliance_status
FROM system.information_schema.tables t
WHERE t.table_catalog LIKE 'prod_%'  --On peut filtrer sur TABLE_CATALOG <> '__databricks_internal'
  AND t.table_schema != 'information_schema';                                     


/*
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
*/
