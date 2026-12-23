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
    comment IS NULL
    OR TRIM(comment) = ''
)
ORDER BY table_catalog, table_schema, table_name, ordinal_position;
