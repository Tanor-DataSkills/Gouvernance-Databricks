# A01 – Inventaire de l'existant Unity Catalog

## Objectif : 
Vérifier si les catalogues, schémas, tables et vues ciblés par le projet existent déjà.

Où regarder ?

- Catalog Explorer.

- Unity Catalog.

- Schémas des catalogues prod_manufacturing, prod_supply_chain, prod_rd_qualite, prod_governance.

- Objets déjà créés dans les environnements DEV, UAT et PROD.

**Requête 1 – Inventaire des catalogues**

>
    SHOW CATALOGS;
>

**Requête 2 – Inventaire des schémas**

>
    SELECT
        catalog_name,
        schema_name,
        schema_owner,
        comment
     FROM system.information_schema.schemata
     ORDER BY catalog_name, schema_name;
>


**Requête 3 – Inventaire des tables et vues**

>

    SELECT
        table_catalog,
        table_schema,
        table_name,
        table_type,
        comment
     FROM system.information_schema.tables
       WHERE table_catalog IN (
        'prod_manufacturing',
        'prod_supply_chain',
        'prod_rd_qualite',
        'prod_governance'
      )
       ORDER BY
       table_catalog,
       table_schema,
       table_name;
>
    
**Requête 4 – Vérifier les objets qui entreraient en conflit avec le socle**

>
    SELECT
        table_catalog,
        table_schema,
        table_name,
        table_type
    FROM system.information_schema.tables
    WHERE table_catalog = 'prod_governance'
          AND table_schema IN (
          'registry',
          'abac',
          'audit',
          'lineage',
          'sharing'
       )
    ORDER BY table_schema, table_name;
>

<img width="1039" height="546" alt="image" src="https://github.com/user-attachments/assets/0e72815c-b9ce-4151-9453-534c35e98926" />
