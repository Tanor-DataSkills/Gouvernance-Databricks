SELECT
    table_catalog,
    table_schema,
    table_name,
    table_owner,
    comment
FROM system.information_schema.tables
WHERE table_catalog IN (
    'prod_manufacturing',
    'prod_supply_chain',
    'prod_rd_qualite'
)
AND (
    comment IS NULL
    OR TRIM(comment) = ''
)
ORDER BY table_catalog, table_schema, table_name;
