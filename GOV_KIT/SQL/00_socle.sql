-- 00_socle.sql : catalogue de gouvernance, schémas, droits. Idempotent.
CREATE CATALOG IF NOT EXISTS prod_governance COMMENT 'Registres, audit, policies ABAC, sharing';
CREATE SCHEMA IF NOT EXISTS prod_governance.registry COMMENT 'Registres : DDL, rétention, contrats';
CREATE SCHEMA IF NOT EXISTS prod_governance.abac     COMMENT 'Fonctions de masque et de filtre';
CREATE SCHEMA IF NOT EXISTS prod_governance.audit    COMMENT 'Archive des audit logs';
CREATE SCHEMA IF NOT EXISTS prod_governance.lineage  COMMENT 'Vues de lineage et impact';
CREATE SCHEMA IF NOT EXISTS prod_governance.sharing  COMMENT 'Vues exposées via Delta Sharing';

GRANT USE CATALOG, USE SCHEMA, SELECT ON CATALOG prod_governance TO `GRP_DBX_STEWARDS_PROD`;
GRANT USE CATALOG, USE SCHEMA, SELECT ON SCHEMA prod_governance.audit TO `GRP_DBX_AUDITORS`;
GRANT USE CATALOG ON CATALOG prod_governance TO `GRP_DBX_AUDITORS`;
-- Les fonctions ABAC doivent être exécutables par tous les lecteurs concernés
GRANT USE SCHEMA, EXECUTE ON SCHEMA prod_governance.abac TO `account users`;
GRANT USE CATALOG ON CATALOG prod_governance TO `account users`;
-- Écriture des jobs
GRANT USE CATALOG, USE SCHEMA, SELECT, MODIFY, CREATE TABLE ON CATALOG prod_governance TO `GRP_DBX_SP_PIPELINES`;

-- Pré-requis hors SQL (admin compte) : activer les system schemas access, lakeflow, query, compute
-- via l'API "system schemas" du metastore.
