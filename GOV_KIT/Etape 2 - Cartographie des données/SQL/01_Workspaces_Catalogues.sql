

--GET /api/2.1/unity-catalog/metastores/{metastore_id}
--GET /api/2.1/unity-catalog/workspace-bindings/{catalog_name}

--liste les catalogues visibles

SELECT DISTINCT catalog_name
FROM system.information_schema.catalogs
ORDER BY catalog_name;
