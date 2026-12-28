
Le livrable fichier Excel reste un format de livraison/archive/revue utile pour la signature formelle ou l'envoi hors plateforme. Après chaque réunion, une version du livrable obtenue doit être archivé et historisée(sharepoint ou dossier):

L01_Data_Asset_Inventory_Gouvernance_UC_Auto_v1_28-12-28.xls

L01_Data_Asset_Inventory_Gouvernance_UC_Auto_v2_29-12-28.xls

L01_Data_Asset_Inventory_Gouvernance_UC_Auto_v3_30-12-28.xls

Toutes les saisies humaines après les réunions: au lieu d'éditer directement dans Excel à chaque fois, il est préférable que les référentiels (ref_data_owners, ref_anomalies_registre, ref_plan_actions) soient mis à jour dans Unity Catalog (via updates.sql ou validation.sql) afin que le dashboard reflète l'état à jour sans ressaisie.

Pour des besoins de consultation, nous créons en parallèle des dashboards Databricks offrant la consultation temps réel / rafraîchie directement sur le périmètre. Les données et vues de ce livrable L01 peuvent être exposées directement dans un Databricks AI/BI Dashboard (ou Lakeview dashboard) alimenté par les tables et vues de prod_governance.registry et prod_governance.lineage.
