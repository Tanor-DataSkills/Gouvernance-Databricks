
/*=====================================================================================================================================================================================================
--                                                              M01 : ENVIRONMENT CHECK
--                                                              Mode : READ ONLY

 Objectif : Faire un contrôle de prérequis et de périmètre en lecture seule. Dans un projet de gouvernance Databricks (basé sur Unity Catalog), il sert à valider ce que l'identité d'exécution peut voir
  et quels schémas/tables système sont accessibles avant de lancer des audits de permissions, de lignage (lineage) ou de volumétrie.
  
  Résultat attendu : Liste des catalogs accessibles / Identité utilisée pour l'audit / Confirmation de l'accès à Information Schema / Identification des schémas système disponibles.
====================================================================================================================================================================================================

-- 1. Catalogs visibles 
-- Liste tous les catalogues Unity Catalog sur lesquels l'utilisateur courant possède au moins un privilège (BROWSE, USE CATALOG, etc.). 
-- Un catalogue absent ici n'est pas forcément inexistant : il peut être masqué par l'absence de droits*/
  
SHOW CATALOGS;

-- 2. Vérifier les vues d'inventaire
-- Capture le contexte de session et l'horodatage de l'audit. Crucial en gouvernance pour tracer qui a exécuté le diagnostic, quand, 
-- et dans quel catalogue/schéma par défaut (utile si des requêtes ultérieures utilisent des noms non qualifiés)

SELECT
    CURRENT_CATALOG() AS current_catalog,
    CURRENT_SCHEMA() AS current_schema,
    CURRENT_USER() AS execution_identity,
    CURRENT_TIMESTAMP() AS assessment_timestamp;

-- 3. Vérifier les catalogs exposés par Information Schema
SELECT
    CATALOG_NAME,
    CATALOG_OWNER,
    COMMENT
FROM system.information_schema.catalogs
ORDER BY CATALOG_NAME;

-- 4. Vérifier la disponibilité des System Tables(Quels schémas du catalogue system (les System Tables Databricks) sont activés et visibles).
-- L'absence de access, billing ou information_schema indique souvent qu'un schéma système n'est pas activé dans le metastore ou que l'auditeur n'a pas USE SCHEMA / SELECT

SHOW SCHEMAS IN system;

-- 5. Vérifier les tables de lineage(Contrôle la disponibilité des tables d'audit et de lignage (par exemple audit, table_lineage, column_lineage, selon l'activation des system tables). 
-- Indispensable pour savoir si l'analyse d'impact et la traçabilité des accès sont exploitables.

SHOW TABLES IN system.access;

-- 6. Vérifier les vues de gouvernance disponibles(Liste les vues d'inventaire disponibles dans system.information_schema (catalogs, schemata, tables, columns, table_privileges, etc.) 
-- pour vérifier sur quelles vues d'inventaire s'appuieront les scripts d'audit suivants (M02, M03, etc.))

SHOW TABLES IN system.information_schema;
