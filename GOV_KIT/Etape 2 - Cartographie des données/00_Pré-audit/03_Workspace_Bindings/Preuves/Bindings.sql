 -- Détecter les bindings de catalogues prod_* vers des workspaces non-prod (à croiser avec workspace_id UAT/DEV)
       SELECT b.catalog_name,
         c.catalog_owner,
         b.workspace_id,
         b.binding_type,
          CASE
           WHEN b.catalog_name LIKE 'prod_%'
            AND b.catalog_name != 'prod_governance'
            AND CAST(b.workspace_id AS STRING) != '<WORKSPACE_ID_PROD>'
           THEN 'ANOMALIE_POTENTIELLE (ANO_UAT_PROD_BINDING)'
           ELSE 'A_VERIFIER'
          END AS pre_diagnostic
       FROM system.information_schema.catalog_workspace_bindings b
       LEFT JOIN system.information_schema.catalogs c
        ON b.catalog_name = c.catalog_name
       WHERE b.catalog_name LIKE 'prod_%'
      ORDER BY b.catalog_name, b.workspace_id;
