
SELECT
     table_catalog,
     table_schema,
     table_name,
     column_name,
     mask_name,
     using_columns
 FROM system.information_schema.column_masks
 ORDER BY table_catalog, table_schema, table_name, column_name;
