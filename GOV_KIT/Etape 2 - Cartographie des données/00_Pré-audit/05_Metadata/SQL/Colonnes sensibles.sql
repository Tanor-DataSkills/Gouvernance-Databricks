SELECT
    table_catalog,
    table_schema,
    table_name,
    column_name,
    data_type,
    comment
FROM system.information_schema.columns
WHERE table_catalog IN (
    'prod_manufacturing',
    'prod_supply_chain',
    'prod_rd_qualite'
)
AND (
    LOWER(column_name) LIKE '%nom%'
    OR LOWER(column_name) LIKE '%prenom%'
    OR LOWER(column_name) LIKE '%email%'
    OR LOWER(column_name) LIKE '%matricule%'
    OR LOWER(column_name) LIKE '%vin%'
    OR LOWER(column_name) LIKE '%telephone%'
    OR LOWER(column_name) LIKE '%adresse%'
)
ORDER BY table_catalog, table_schema, table_name;
