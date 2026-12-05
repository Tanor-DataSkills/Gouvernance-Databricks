--Objectif : confirmer les conditions techniques d'accès et le périmètre de l'audit.
--Vérifier qui exécute la requête, dans quel périmètre de gouvernance il se trouve, et s'il possède un rôle d'administration au niveau du compte Databricks
--Preuve à conserver : capture de la configuration Metastore et liste des Workspace IDs.

SELECT current_metastore(), current_user(), current_catalog();
SELECT is_account_group_member('GRP_DBX_ADMIN_UC') AS suis_admin_uc;
