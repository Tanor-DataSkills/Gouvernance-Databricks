 Fonctions de masquage dynamique (Column Masks PII / VIN)

Dans Databricks, il est possible de mettre en place des fonctions de masquage (Column Masking) afin de protéger les données sensibles, notamment les informations personnelles, financières ou confidentielles.

La solution recommandée repose sur Unity Catalog et les fonctions SQL définies par l'utilisateur (UDF).

L'objectif est de permettre aux utilisateurs autorisés de consulter les données en clair, tandis que les autres utilisateurs voient une valeur masquée, sans modifier physiquement les données stockées dans les tables.

La liste des colonnes à masquer:

<img width="1454" height="246" alt="image" src="https://github.com/user-attachments/assets/723359e0-2432-4f64-972e-60f221ed04f5" />

Les quatre instructions créent (ou remplacent) des UDF scalaires SQL dans le schéma prod_governance.abac, destinées à être attachées à des colonnes via ALTER TABLE ... ALTER COLUMN ... SET MASK prod_governance.abac.<fn>.

## 1- Création des fonctions de masquage de colonnes

>
      -- 1. Masquage des matricules opérateurs
      CREATE OR REPLACE FUNCTION prod_governance.abac.mask_matricule(val STRING)
      RETURNS STRING
      RETURN CASE
          WHEN is_account_group_member('GRP_DBX_RH_PII')
            OR is_account_group_member('GRP_DBX_ADMIN_UC')
            OR is_account_group_member('GRP_DBX_SP_PIPELINES') THEN val
          WHEN val IS NULL THEN NULL
          ELSE CONCAT('MAT-***', RIGHT(val, 2))  --La fonction mask_matricule : conserve les 2 derniers caractères (MAT-***XX).
      END;

      -- 2. Masquage des emails (fournisseurs / opérateurs)
      CREATE OR REPLACE FUNCTION prod_governance.abac.mask_email(val STRING)
      RETURNS STRING
      RETURN CASE
          WHEN is_account_group_member('GRP_DBX_RH_PII')
            OR is_account_group_member('GRP_DBX_STEWARDS_PROD')
            OR is_account_group_member('GRP_DBX_ADMIN_UC')
            OR is_account_group_member('GRP_DBX_SP_PIPELINES') THEN val
          WHEN val IS NULL THEN NULL
          ELSE CONCAT('***@', SPLIT(val, '@')[1]) -- Découper la chaîne val en un tableau en utilisant '@' comme séparateur et récupère le 2ème élément du tableau(***@domaine.com)
      END;

      -- 3. Masquage des IBAN fournisseurs
      CREATE OR REPLACE FUNCTION prod_governance.abac.mask_iban(val STRING)
      RETURNS STRING
      RETURN CASE
          WHEN is_account_group_member('GRP_DBX_FINANCE_COMPTA')
            OR is_account_group_member('GRP_DBX_ADMIN_UC')
            OR is_account_group_member('GRP_DBX_SP_PIPELINES') THEN val
          WHEN val IS NULL THEN NULL
          ELSE CONCAT(LEFT(val, 4), ' **** **** **** ', RIGHT(val, 4))--mask_iban : conserve les 4 premiers caractères (code pays + clé) et les 4 derniers
      END;

      -- 4. Masquage des VIN (traçabilité véhicules / R&D)
      CREATE OR REPLACE FUNCTION prod_governance.abac.mask_vin(val STRING)
      RETURNS STRING
      RETURN CASE
          WHEN is_account_group_member('GRP_DBX_RD_TRACE_FULL')
            OR is_account_group_member('GRP_DBX_ADMIN_UC')
            OR is_account_group_member('GRP_DBX_SP_PIPELINES') THEN val
          WHEN val IS NULL THEN NULL
          ELSE CONCAT(LEFT(val, 3), '***********', RIGHT(val, 3))--conserve le WMI (3 premiers caractères) et les 3 derniers
      END;
 >


## 2- Rattachement des Column Masks aux tables

Les Mask fonctions déjà créées doivent être rattachées aux tables

>
     -- 1. Attacher les masques PII / VIN
      ALTER TABLE prod_manufacturing.bronze_mes.raw_operator_badges
      ALTER COLUMN matricule SET MASK prod_governance.abac.mask_matricule;

      ALTER TABLE prod_supply_chain.bronze_achats.raw_supplier_contacts
      ALTER COLUMN email SET MASK prod_governance.abac.mask_email;

      ALTER TABLE prod_supply_chain.bronze_achats.raw_supplier_contacts
      ALTER COLUMN iban SET MASK prod_governance.abac.mask_iban;

      ALTER TABLE prod_rd_qualite.gold_tracabilite_pieces.genealogie_pieces_securite
      ALTER COLUMN vin SET MASK prod_governance.abac.mask_vin;
 >    


## 3- Tester le comportement
Il est indispensable de tester les fonctions avec différents profils utilisateurs.

Exécuter la requête suivante :
