/* Verification de la reussite du 00_socle.sql
A executer après l'execution de 00_socle.sql
- prod_governance.registry.ref_workspaces
- prod_governance.registry.ref_anomalies_registre
- prod_governance.registry.ref_plan_actions
- prod_governance.registry.ref_data_owners 
*/

SELECT COUNT(*)  
FROM  prod_governance.registry.ref_workspaces

--Affichage de l'historique complet
DESCRIBE HISTORY prod_governance.registry.ref_workspaces;
