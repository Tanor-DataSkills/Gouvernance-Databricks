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


/* Requete alternative avec  WHERE appliqué sur table_type = 'BASE TABLE' et non sur les catalog de prod WHERE table_catalog IN ('prod_manufacturing','prod_supply_chain','prod_rd_qualite')
 --Cette requête identifie les tables physiques sans description.
 SELECT
     table_catalog,
     table_schema,
     table_name,
     comment AS table_description
 FROM system.information_schema.tables
 WHERE table_type = 'BASE TABLE'
   AND (
       comment IS NULL
       OR TRIM(comment) = ''
   );*/
