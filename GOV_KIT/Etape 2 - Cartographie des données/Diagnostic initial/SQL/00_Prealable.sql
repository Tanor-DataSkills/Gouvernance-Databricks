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
