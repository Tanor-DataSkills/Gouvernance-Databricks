--Exemple de requête SQL de contrôle ciblé(par schéma et par table) :

--Vérifier les permissions sur le schema
     SHOW GRANTS ON SCHEMA
     prod_manufacturing.bronze_mes;


--Vérifier ensuite les permissions sur les tables sensibles :
     SHOW GRANTS ON TABLE
     prod_manufacturing.bronze_mes.raw_operator_badges;


--Vérification des données personnelles
    DESCRIBE TABLE EXTENDED
    prod_manufacturing.bronze_mes.raw_operator_badges;


--Puis examiner les colonnes :
    DESCRIBE TABLE
    prod_manufacturing.bronze_mes.raw_operator_badges;
