Analyse de Parité DEV / UAT / PROD


WITH env_tables AS (
  SELECT regexp_replace(table_catalog, '^(dev|uat|prod)_', '') AS domain_name,
         table_schema,
         table_name,
         MAX(CASE WHEN table_catalog LIKE 'dev_%'  THEN table_type END) AS in_dev,
         MAX(CASE WHEN table_catalog LIKE 'uat_%'  THEN table_type END) AS in_uat,
         MAX(CASE WHEN table_catalog LIKE 'prod_%' THEN table_type END) AS in_prod
  FROM system.information_schema.tables
  WHERE table_schema != 'information_schema'
    AND table_catalog NOT LIKE '%governance%'
  GROUP BY 1, 2, 3
)
SELECT * FROM env_tables
WHERE in_dev IS NULL OR in_uat IS NULL OR in_prod IS NULL
ORDER BY domain_name, table_schema;
