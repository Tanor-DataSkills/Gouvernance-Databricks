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

## 4. Étape 3 — Attacher le Row Filter et les Column Masks aux tables

>
     -- 1. Attacher le filtre de ligne (RLS) sur fact_oee_journalier (ANO-06)
     ALTER TABLE prod_manufacturing.gold_oee.fact_oee_journalier
     SET ROW FILTER prod_governance.abac.filter_site_usine ON (code_usine);

     -- 2. Attacher les masques PII / VIN
     ALTER TABLE prod_manufacturing.bronze_mes.raw_operator_badges
     ALTER COLUMN matricule SET MASK prod_governance.abac.mask_matricule;

     ALTER TABLE prod_supply_chain.bronze_achats.raw_supplier_contacts
     ALTER COLUMN email SET MASK prod_governance.abac.mask_email;

     ALTER TABLE prod_supply_chain.bronze_achats.raw_supplier_contacts
     ALTER COLUMN iban SET MASK prod_governance.abac.mask_iban;

     ALTER TABLE prod_rd_qualite.gold_tracabilite_pieces.genealogie_pieces_securite
     ALTER COLUMN vin SET MASK prod_governance.abac.mask_vin;
>

## 5. Étape 4 — Tests de validation et preuves d'audit

Exécutez une matrice de tests sous 4 profils (un utilisateur GRP_DBX_USINE_BRON, un utilisateur GRP_DBX_USINE_DOUAI, un membre GRP_DBX_DIRECTION_INDUS / STEWARDS_PROD, et un compte sans groupe PII) et conservez les sorties CSV + query_id :

>
     -- Test RLS : chaque usine ne doit voir QUE son code_usine
      SELECT code_usine, COUNT(*) AS nb_lignes
      FROM prod_manufacturing.gold_oee.fact_oee_journalier
      GROUP BY code_usine
      ORDER BY code_usine;

      -- Vérification des tags, filtres et masques déclarés dans UC
      SELECT table_catalog, table_schema, table_name, tag_name, tag_value
      FROM system.information_schema.table_tags
      WHERE table_catalog IN ('prod_manufacturing', 'prod_supply_chain', 'prod_rd_qualite')
      ORDER BY table_catalog, table_schema, table_name, tag_name;

      SELECT table_catalog, table_schema, table_name, column_name, tag_name, tag_value
      FROM system.information_schema.column_tags
      WHERE table_catalog IN ('prod_manufacturing', 'prod_supply_chain', 'prod_rd_qualite')
      ORDER BY table_catalog, table_schema, table_name, column_name;

      DESCRIBE TABLE EXTENDED prod_manufacturing.gold_oee.fact_oee_journalier;
>

## 6. Clôture de ACT-06 et ANO-06 dans les référentiels

Une fois les tests validés par les usines et le RSSI il faut organiser un point avec le comité ((ou à minima avec les parties prenantes concernées : M. Laurent Moreau pour prod_manufacturing, RSSI / DPO et un représentant des usines) pour présentation et validation de la correction des ANO-06 via l'action ACT-06.

### L'enchaînement recommandé (3 temps)

### A- Avant le comité — Passage au statut EN_VERIFICATION (ou EN_RECETTE)**

- Une fois les tags UC, le ROW FILTER (filter_site_usine) et les COLUMN MASK déployés et testés techniquement en UAT puis PROD, ne passez pas tout de suite en CLOS.

- Basculez ANO-06 en EN_VERIFICATION et ACT-06 en EN_VALIDATION avec les preuves de tests (requêtes exécutées sous un profil Bron, un profil Douai et un profil Direction Industrielle + query_id).

### B- Pendant le comité — Revue et validation des preuves (15–20 min)**

- Présenter la matrice de tests au comité / Data Owner (M. Laurent Moreau) et au RSSI :

  - Bron ne voit que les lignes BRON,

  - Douai ne voit que les lignes DOUAI,

  - La Direction Industrielle et les pipelines conservent la vue complète,

  - Les colonnes PII/VIN sont bien masquées pour les profils non habilités.

- Vérifier qu'aucun dashboard BI (OEE) ni pipeline critique n'a été cassé par l'application de la politique ABAC.

### C- Après le comité — Clôture formelle dans les référentiels**

- Dès que l'accord écrit est acté (compte-rendu ou mail de validation archivé avec les preuves de tests), passez alors ACT-06 à TERMINE et ANO-06 à CLOS dans ref_plan_actions et ref_anomalies_registre, en référençant la date du comité dans analyst_notes.

Une fiche de recette / checklist de tests RLS & ABAC prête à être projetée ou jointe au dossier du comité de validation (M. Laurent Moreau, RSSI / DPO, représentants usines) pour ACT-06 et ANO-06.

### D- Grille de recette fonctionnelle (à remplir en séance)

<img width="1806" height="554" alt="image" src="https://github.com/user-attachments/assets/aaa292ed-34a0-43dd-bc1c-548ebeccdb70" />

### E- Requêtes de vérification technique (préparation preuves)

>
     -- A. Vérifier l'attachement effectif du Row Filter et des Column Masks
     DESCRIBE TABLE EXTENDED prod_manufacturing.gold_oee.fact_oee_journalier;
     DESCRIBE TABLE EXTENDED prod_manufacturing.bronze_mes.raw_operator_badges;
     DESCRIBE TABLE EXTENDED prod_supply_chain.bronze_achats.raw_supplier_contacts;
     DESCRIBE TABLE EXTENDED prod_rd_qualite.gold_tracabilite_pieces.genealogie_pieces_securite;

     -- B. Contrôler la cohérence des tags UC (tables & colonnes)
     SELECT table_catalog, table_schema, table_name, tag_name, tag_value
     FROM system.information_schema.table_tags
     WHERE table_catalog IN ('prod_manufacturing', 'prod_supply_chain', 'prod_rd_qualite')
       AND tag_name IN ('criticality', 'regulatory', 'domain', 'abac_rls')
     ORDER BY table_catalog, table_schema, table_name, tag_name;

     SELECT table_catalog, table_schema, table_name, column_name, tag_name, tag_value
     FROM system.information_schema.column_tags
     WHERE table_catalog IN ('prod_manufacturing', 'prod_supply_chain', 'prod_rd_qualite')
       AND tag_name IN ('pii_type', 'site_usine', 'abac_key')
     ORDER BY table_catalog, table_schema, table_name, column_name;

     -- C. Contrôler les éventuelles erreurs d'exécution récentes sur la table OEE (audit logs)
     SELECT event_time, user_identity.email AS user_email, action_name, request_params
     FROM system.access.audit
     WHERE event_date >= current_date() - INTERVAL 7 DAYS
       AND request_params['full_name_arg'] = 'prod_manufacturing.gold_oee.fact_oee_journalier'
       AND response.status_code != 200
     ORDER BY event_time DESC
     LIMIT 50;
>

### F- Critères d'acceptation & décision du comité

- Go clôture (CLOS / TERMINE) : 100 % des tests RLS-01 à BI-01 en OK, aucune fuite inter-sites constatée, accord écrit de M. Laurent Moreau et du RSSI.

- Go avec réserves (EN_VERIFICATION maintenu) : masques et RLS actifs en production, mais ajustement mineur planifié (ex. périmètre d'un groupe ou rafraîchissement d'un rapport BI) avec échéance datée.

- No-Go (EN_COURS) : tout écart de cloisonnement ou régression critique sur un pipeline de production.

Dès les métiers valident que cloisonnement inter-sites est respecté, les tags configurés et les colonnes sensibles sont masquées alors on passe à la cloture de ACT-06 et ANO-06 dans le referentiel:

>
    -- À exécuter UNIQUEMENT APRÈS la validation en comité
    UPDATE prod_governance.registry.ref_plan_actions
    SET status     = 'TERMINE',
        updated_by = current_user(),
        updated_at = current_timestamp()
    WHERE action_id = 'ACT-06';

    UPDATE prod_governance.registry.ref_anomalies_registre
    SET status        = 'CLOS',
        analyst_notes = CONCAT(COALESCE(analyst_notes, ''), ' | Validé en comité C03 le 30/12/2026 (M. Moreau + RSSI) — preuves RLS/ABAC archivées.'),
        updated_by    = current_user(),
        updated_at    = current_timestamp()
    WHERE anomaly_id = 'ANO-06';
>

**En résumé :** 

On déploie et on teste → on met EN_VERIFICATION → le comité valide les preuves → on passe à CLOS / TERMINE.
