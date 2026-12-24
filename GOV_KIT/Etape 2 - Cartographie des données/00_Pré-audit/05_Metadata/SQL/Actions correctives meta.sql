 --Exemple de correction dans Databricks 
 COMMENT ON TABLE
 catalog_name.schema_name.customers
 IS 'Table contenant les informations personnelles des clients, utilisée pour la gestion de la relation client.';


--Pour le Data Owner, si vous retenez une convention de tagging
     ALTER TABLE
     catalog_name.schema_name.customers
     SET TAGS ('data_owner' = 'customer_management');
