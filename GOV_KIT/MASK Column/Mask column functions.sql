-- Création des fonctions de masquage de colonnes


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
 
