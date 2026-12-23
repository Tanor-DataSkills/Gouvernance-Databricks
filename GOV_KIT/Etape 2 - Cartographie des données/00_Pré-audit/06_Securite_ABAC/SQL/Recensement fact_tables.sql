--Requête à appliquer sur le schéma qui alimente les dashboards
 SHOW TABLES IN production.oee;


--Pour chaque Fact table recensé on identifie la colonne clé usine
DESCRIBE TABLE EXTENDED production.oee.indicateurs_oee;
