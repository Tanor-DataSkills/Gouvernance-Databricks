WITH pii_tables AS (
    SELECT DISTINCT
        catalog_name,
        schema_name,
        table_name
    FROM system.information_schema.column_tags
    WHERE LOWER(tag_name) = 'pii'
      AND LOWER(tag_value) IN ('true', 'yes', 'oui', '1')
),
owner_metadata AS (
    SELECT
        catalog_name,
        schema_name,
        table_name,
        MAX(TRIM(tag_value)) AS data_owner
    FROM system.information_schema.table_tags
    WHERE LOWER(tag_name) = 'data_owner'
      AND TRIM(tag_value) <> ''
    GROUP BY catalog_name, schema_name, table_name
),
tables_enriched AS (
    SELECT
        t.table_catalog AS `Catalog`,
        t.table_schema AS `Schema`,
        t.table_name AS `Table`,
        CASE
            WHEN p.table_name IS NOT NULL THEN 'Oui'
            ELSE 'Non'
        END AS PII,
        CASE
            WHEN t.comment IS NULL OR TRIM(t.comment) = '' THEN 'Absente'
            ELSE 'Présente'
        END AS Description,
        COALESCE(o.data_owner, 'Absent') AS Owner
    FROM system.information_schema.tables t
    LEFT JOIN pii_tables p
        ON t.table_catalog = p.catalog_name
       AND t.table_schema  = p.schema_name
       AND t.table_name    = p.table_name
    LEFT JOIN owner_metadata o
        ON t.table_catalog = o.catalog_name
       AND t.table_schema  = o.schema_name
       AND t.table_name    = o.table_name
    WHERE t.table_type IN ('BASE TABLE', 'MANAGED', 'EXTERNAL')
      -- Optionnel : restreindre au périmètre du projet
      -- AND t.table_catalog IN ('prod_manufacturing', 'prod_supply_chain', 'prod_rd_qualite')
)
SELECT
    `Catalog`,
    `Schema`,
    `Table`,
    PII,
    Description,
    Owner,
    CASE
        WHEN PII = 'Non' THEN 'Hors périmètre'
        WHEN Owner = 'Absent' THEN 'Non conforme'
        WHEN Description = 'Absente' THEN 'À contrôler'
        ELSE 'Conforme'
    END AS `Résultat`
FROM tables_enriched
ORDER BY `Catalog`, `Schema`, `Table`;
