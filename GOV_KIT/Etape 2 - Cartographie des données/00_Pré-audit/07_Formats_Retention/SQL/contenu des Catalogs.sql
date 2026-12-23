

     WITH env_tables AS (
    SELECT
        regexp_replace(
            table_catalog,
            '^(dev|uat|prod)_',
            ''
        ) AS domain_name,

        table_schema,
        table_name,

        MAX(CASE WHEN table_catalog LIKE 'dev_%'
            THEN table_type END) AS in_dev,

        MAX(CASE WHEN table_catalog LIKE 'uat_%'
            THEN table_type END) AS in_uat,

        MAX(CASE WHEN table_catalog LIKE 'prod_%'
            THEN table_type END) AS in_prod

    FROM system.information_schema.tables

    WHERE table_schema != 'information_schema'
      AND table_catalog NOT LIKE '%governance%'

    GROUP BY 1, 2, 3
   )

    SELECT
       domain_name,
       table_schema,
       table_name,
       in_dev,
       in_uat,
       in_prod,

    CASE
        WHEN in_dev IS NULL
            THEN 'ABSENT_DEV'

        WHEN in_uat IS NULL
            THEN 'ABSENT_UAT'

        WHEN in_prod IS NULL
            THEN 'ABSENT_PROD'

        WHEN in_dev != in_uat
          OR in_uat != in_prod
            THEN 'TYPE_DIFFERENT'

        ELSE 'CONFORME'
      END AS controle_parite

     FROM env_tables

     ORDER BY domain_name, table_schema, table_name;
