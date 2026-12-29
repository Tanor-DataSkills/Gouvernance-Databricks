# Implémentation du chantier C03 (Tags UC, Row-Level Security / Filtres de lignes & Column Masks PII/VIN) dans le schema prod_governance.abac


Lors du pré-audit dans le chantier 1 on avait conclu la présence d'un cloisonnement inter-sites non respecté parce qu'une Fact table (prod_manufacturing.gold_oee.fact_oee_journalier) dont les groupes usines (GRP_DBX_USINE_BRON, DOUAI) ont SELECT sur la table globale sans filtre de ligne (RLS) : chaque usine voit les KPI des autres sites.

Pour une sécurité complète des données les actions requises consisteraient à :
- Appliquer les tags UC (pii_type, site_usine, criticality)
- Déployer les fonctions de masquage (matricules, emails, IBAN, VIN) et filtres de lignes (Bron/Douai/Valenciennes) dans prod_governance.abac.

Ci-dessous le guide d'implémentation complet du chantier C03 (Tags UC, Row-Level Security / Filtres de lignes & Column Masks PII/VIN) dans prod_governance.abac, avec une priorité immédiate sur la sécurisation de prod_manufacturing.gold_oee.fact_oee_journalier (ANO-06) puis le déploiement des masques PII/VIN (ACT-06).

## 1. Procédure et prérequis avant exécution

### 1- Vérifier les groupes Entra ID / SCIM : 

Confirmer l'existence exacte dans l'Account Console des groupes suivants (adaptez si besoin) :

- Sites : GRP_DBX_USINE_BRON, GRP_DBX_USINE_DOUAI, GRP_DBX_USINE_VALENCIENNES

- Transverses / privilégiés : GRP_DBX_DIRECTION_INDUS, GRP_DBX_STEWARDS_PROD, GRP_DBX_RH_PII, GRP_DBX_SP_PIPELINES, GRP_DBX_ADMIN_UC

### 2- Contrôler les valeurs exactes de la colonne code_usine dans prod_manufacturing.gold_oee.fact_oee_journalier (ex. 'BRON', 'DOUAI', 'VALENCIENNES').

### 3- Droits requis :

Exécuter depuis ws-auto-prod avec un compte disposant de CREATE FUNCTION sur prod_governance.abac et de MANAGE / OWNER sur les tables cibles (plus EXECUTE sur prod_governance.abac déjà accordé à account users dans 00_socle.sql).

### 4- Tester d'abord en UAT (uat_manufacturing), puis déployer en PROD pour éviter toute coupure de dashboard BI ou de pipeline ETL.

## 2. Étape 1 — Créer les fonctions ABAC dans prod_governance.abac

## A. Filtre de ligne multi-usines (Row Filter sur code_usine)

Nous allons créer une fonction SQL filter_site_usine dans le schema prod_governance.abac qui sera appelée lors de chaque consultation des tables de production.

Cette fonction aura une responsabilité unique :

Déterminer si l'utilisateur connecté peut consulter les lignes associées à une usine donnée.
En prince la fonction filter_site_usine va récupérer pour chaque Fact table la valeur du champs code_usine et filtrer la vue selon l'utilisateur connecté.

>
     CREATE OR REPLACE FUNCTION prod_governance.abac.filter_site_usine(code_usine STRING)
     RETURNS BOOLEAN
     RETURN (
         -- Accès global pour la direction, les stewards, les admins et les pipelines ETL
         is_account_group_member('GRP_DBX_DIRECTION_INDUS')
         OR is_account_group_member('GRP_DBX_STEWARDS_PROD')
         OR is_account_group_member('GRP_DBX_ADMIN_UC')
         OR is_account_group_member('GRP_DBX_SP_PIPELINES')
         -- Cloisonnement strict par usine
         OR (is_account_group_member('GRP_DBX_USINE_BRON')         AND UPPER(code_usine) = 'BRON')
         OR (is_account_group_member('GRP_DBX_USINE_DOUAI')        AND UPPER(code_usine) = 'DOUAI')
         OR (is_account_group_member('GRP_DBX_USINE_VALENCIENNES') AND UPPER(code_usine) = 'VALENCIENNES')
     );
>

## B. Fonctions de masquage dynamique (Column Masks PII / VIN)

Dans Databricks, il est possible de mettre en place des fonctions de masquage (Column Masking) afin de protéger les données sensibles, notamment les informations personnelles, financières ou confidentielles.

La solution recommandée repose sur Unity Catalog et les fonctions SQL définies par l'utilisateur (UDF).

L'objectif est de permettre aux utilisateurs autorisés de consulter les données en clair, tandis que les autres utilisateurs voient une valeur masquée, sans modifier physiquement les données stockées dans les tables.

La liste des colonnes à masquer:

<img width="1454" height="246" alt="image" src="https://github.com/user-attachments/assets/723359e0-2432-4f64-972e-60f221ed04f5" />

Les quatre instructions créent (ou remplacent) des UDF scalaires SQL dans le schéma prod_governance.abac, destinées à être attachées à des colonnes via ALTER TABLE ... ALTER COLUMN ... SET MASK prod_governance.abac.<fn>.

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


## 3. Étape 2 — Appliquer les Tags Unity Catalog (pii_type, site_usine, criticality)


### Référentiel de tags des tables et colonnes

Le référentiel de tags doit etre élaboré lors de la phase de pré-audit

<img width="1855" height="364" alt="image" src="https://github.com/user-attachments/assets/f313a20c-3b8e-4dc8-b996-b213cfc87c54" />


>
     -- 1. Tags sur la Fact table OEE (cloisonnement multi-usines)
      ALTER TABLE prod_manufacturing.gold_oee.fact_oee_journalier
      SET TAGS ('criticality' = 'HAUTE', 'domain' = 'manufacturing', 'abac_rls' = 'site_usine');

      ALTER TABLE prod_manufacturing.gold_oee.fact_oee_journalier
      ALTER COLUMN code_usine SET TAGS ('site_usine' = 'MULTI_SITES', 'abac_key' = 'row_filter');

     -- 2. Tags PII sur badges opérateurs
      ALTER TABLE prod_manufacturing.bronze_mes.raw_operator_badges
      SET TAGS ('criticality' = 'CRITIQUE', 'regulatory' = 'RGPD');

      ALTER TABLE prod_manufacturing.bronze_mes.raw_operator_badges
      ALTER COLUMN matricule SET TAGS ('pii_type' = 'matricule');

     -- 3. Tags PII sur contacts fournisseurs (adapter les noms de colonnes si besoin)
      ALTER TABLE prod_supply_chain.bronze_achats.raw_supplier_contacts
      SET TAGS ('criticality' = 'CRITIQUE', 'regulatory' = 'RGPD');

      ALTER TABLE prod_supply_chain.bronze_achats.raw_supplier_contacts
      ALTER COLUMN email SET TAGS ('pii_type' = 'email');

      ALTER TABLE prod_supply_chain.bronze_achats.raw_supplier_contacts
      ALTER COLUMN iban SET TAGS ('pii_type' = 'iban');

    -- 4. Tags VIN / Traçabilité IATF 16949
      ALTER TABLE prod_rd_qualite.gold_tracabilite_pieces.genealogie_pieces_securite
      SET TAGS ('criticality' = 'CRITIQUE', 'regulatory' = 'IATF_16949_15Y_RGPD');

      ALTER TABLE prod_rd_qualite.gold_tracabilite_pieces.genealogie_pieces_securite
      ALTER COLUMN vin SET TAGS ('pii_type' = 'vin');
>
