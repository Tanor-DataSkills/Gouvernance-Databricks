# Exécuter 00_socle.sql (v3)

Créer le catalogue prod_governance, les 5 schémas (registry, abac, audit, lineage, sharing), les droits de base et les 4 tables de référentiel humain (ref_workspaces, ref_data_owners, ref_anomalies_registre, ref_plan_actions), alimentées via MERGE INTO ... WHEN NOT MATCHED THEN INSERT.

## 1. Préparation avant exécution

**Dossier de pré-audit archivé :**
Vérifier la présence des exports A–D, des captures UI, de la fiche de traçabilité et du manifeste SHA-256 horodaté.

**Identité & privilèges :** 
Exécuter depuis ws-auto-prod (France Central) avec un compte disposant de CREATE CATALOG sur le metastore (ou GRP_DBX_ADMIN_UC) et de la possibilité d'accorder des privilèges aux groupes/principaux référencés.

**Groupes & identités Entra ID :** 
Confirmer l'existence exacte de GRP_DBX_STEWARDS_PROD, GRP_DBX_AUDITORS, GRP_DBX_SP_PIPELINES et account users (la casse et les backticks doivent correspondre au metastore).   

**Vérification des clés du catalogue :** 
S'assurer que 01_ref_catalogue_anomalies.sql sera exécuté juste après (étape 2/5) pour que les detection_key de ref_anomalies_registre trouvent leur correspondance.   

**Périmètre des données initiales :** 
Relire les valeurs MERGE INTO (workspace_id, OWN-01 à OWN-05, ANO-01 à ANO-08, ACT-01 à ACT-08) pour vérifier qu'aucun ID ne correspond déjà à un enregistrement différent en environnement.  

> [!NOTE]
> Il s'agit de bien cerner les valeurs à saisir pour les MERGE into pour les tables 

## Etapes d'execution:

### Étape 1 — Création du catalogue de gouvernance

CREATE CATALOG IF NOT EXISTS prod_governance isole tout le dispositif de pilotage (registres, ABAC, audit, lignage, sharing) dans un catalogue dédié, sans toucher aux catalogues métiers (prod_manufacturing, prod_supply_chain, prod_rd_qualite).

### Étape 2 — Création des 5 schémas fonctionnels

**registry :** tables de référence, inventaires, anomalies, plan d'actions et DDL.

**abac :** fonctions de masquage (column masks) et de filtrage (row filters).

**audit :** archives des logs d'audit.

**lineage :** vues de lignage et d'impact.

**sharing :** vues exposées via Delta Sharing.

### Étape 3 — Attribution des privilèges de base (GRANT)

GRP_DBX_STEWARDS_PROD : lecture/usage sur prod_governance.

GRP_DBX_AUDITORS : accès catalogue + lecture sur prod_governance.audit.

account users : uniquement USE CATALOG + USE SCHEMA, EXECUTE sur prod_governance.abac (nécessaire pour l'évaluation des fonctions ABAC).

GRP_DBX_SP_PIPELINES : droits d'alimentation (SELECT, MODIFY, CREATE TABLE) pour les pipelines techniques.

### Étape 4 — Création des 4 tables Delta de référentiel humain

ref_workspaces, ref_data_owners, ref_anomalies_registre et ref_plan_actions sont créées en USING DELTA avec IF NOT EXISTS et des colonnes de traçabilité (updated_by, updated_at).

### Étape 5 — Alimentation idempotente via MERGE INTO

Chaque bloc compare la source à la table cible sur sa clé primaire (workspace_id, owner_rule_id, anomaly_id, action_id) et n'exécute que WHEN NOT MATCHED THEN INSERT (avec detection_key aligné sur ref_catalogue_anomalies).
