--Préparer l'environnement de diagnostic

--Il faut des Contrôles préalables avant toute requête :

-- Vérifier que le compte dispose des privilèges de consultation nécessaires.

-- Identifier le metastore Unity Catalog associé aux workspaces.

-- Vérifier la disponibilité des catalogues prod_manufacturing, prod_rd_qualite et prod_governance.

-- Vérifier que les tables système nécessaires sont activées et accessibles.

-- Conserver les preuves : captures d'écran, résultats SQL, identifiants de jobs et horodatages.

--Exécuter d'abord :
--Dans un notebook Databricks SQL ou un notebook Python avec SQL Warehouse / cluster compatible Unity Catalog :

-- 1. Identifier le contexte courant
SELECT
    current_catalog() AS current_catalog,
    current_schema() AS current_schema,
    current_user() AS current_user;
    current_timestamp() AS audit_timestamp;

-- 2. Vérifier les catalogues accessibles
SHOW CATALOGS;

-- 3. Identifier les schémas du catalogue cible
SHOW SCHEMAS IN prod_manufacturing;

-- 4. Vérifier les droits de l'identité courante
SHOW GRANTS ON CATALOG prod_manufacturing;
