 WITH columns_env AS (
        SELECT
        regexp_replace(
            table_catalog,
            '^(dev|uat|prod)_',
            ''
        ) AS domain_name,

        table_schema,
        table_name,
        column_name,
        ordinal_position,

        MAX(CASE WHEN table_catalog LIKE 'dev_%'
            THEN data_type END) AS dev_type,

        MAX(CASE WHEN table_catalog LIKE 'uat_%'
            THEN data_type END) AS uat_type,

        MAX(CASE WHEN table_catalog LIKE 'prod_%'
            THEN data_type END) AS prod_type,

        MAX(CASE WHEN table_catalog LIKE 'dev_%'
            THEN is_nullable END) AS dev_nullable,

        MAX(CASE WHEN table_catalog LIKE 'uat_%'
            THEN is_nullable END) AS uat_nullable,

        MAX(CASE WHEN table_catalog LIKE 'prod_%'
            THEN is_nullable END) AS prod_nullable

    FROM system.information_schema.columns

    WHERE table_schema != 'information_schema'
      AND table_catalog NOT LIKE '%governance%'

    GROUP BY 1,2,3,4,5
    )

    SELECT *,
    CASE
        WHEN dev_type IS NULL THEN 'ABSENT_DEV'
        WHEN uat_type IS NULL THEN 'ABSENT_UAT'
        WHEN prod_type IS NULL THEN 'ABSENT_PROD'

        WHEN dev_type != uat_type
          OR uat_type != prod_type
            THEN 'TYPE_DIFFERENT'

        WHEN dev_nullable != uat_nullable
          OR uat_nullable != prod_nullable
            THEN 'NULLABILITY_DIFFERENT'

        ELSE 'CONFORME'
    END AS controle_parite_colonnes

    FROM columns_env

    ORDER BY domain_name, table_schema,
         table_name, ordinal_position;
