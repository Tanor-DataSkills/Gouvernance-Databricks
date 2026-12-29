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

La liste des colonnes à masquer 
