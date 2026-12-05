# Étape 1 – Accès aux métadonnées

system.information_schema ne montre que les objets que l'utilisateur a le droit de voir. Sans accès aux trois catalogues de production, la cartographie serait incomplète sans aucune erreur. Cette étape se fait sous un compte du groupe GRP_DBX_ADMIN_UC.

- [ ] Donner au Data Steward la visibilité des métadonnées, sans accès aux données :
      
>
   GRANT BROWSE ON CATALOG prod_manufacturing TO `GRP_DBX_STEWARDS_PROD`;
   GRANT BROWSE ON CATALOG prod_supply_chain  TO `GRP_DBX_STEWARDS_PROD`;
   GRANT BROWSE ON CATALOG prod_rd_qualite    TO `GRP_DBX_STEWARDS_PROD`;
>

- [ ] Autoriser la lecture du lineage (à faire par un admin du metastore, nécessaire ) :
      
>
   GRANT USE CATALOG ON CATALOG system TO `GRP_DBX_STEWARDS_PROD`;
   GRANT USE SCHEMA  ON SCHEMA system.access TO `GRP_DBX_STEWARDS_PROD`;
   GRANT SELECT ON TABLE system.access.table_lineage TO `GRP_DBX_STEWARDS_PROD`;
>


- [ ] Créer un volume pour l'emplacement des livrables :
      
>
    CREATE VOLUME IF NOT EXISTS prod_governance.registry.livrables COMMENT 'Livrables de gouvernance exportés';
>

- [ ] Vérifier que les trois catalogues sont visibles :

>
    SELECT table_catalog, COUNT(*) AS nb_objets
    FROM system.information_schema.tables
    WHERE table_catalog LIKE 'prod\\_%' AND table_schema <> 'information_schema'
    GROUP BY 1 ORDER BY 1;
>

**Preuve à archiver :** capture du résultat, daté du jour. Si un catalogue manque, le droit BROWSE n'est pas posé : reprendre le premier point.

**Points à valider dans la documentation de votre version :** le privilège BROWSE et les droits d'accès aux tables system.
