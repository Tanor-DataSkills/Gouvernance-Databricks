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
> Il s'agit de bien cerner les valeurs à saisir pour les MERGE into pour les 4 tables ref_workspaces, ref_data_owners, ref_anomalies_registre, ref_plan_actions

## 2. Explication pas à pas de 00_socle.sql

**1- Création du catalogue et des 5 schémas (CREATE ... IF NOT EXISTS)**

- Met en place prod_governance et les schémas registry (DDL, rétention, contrats, référentiels, anomalies), abac (masques/filtres), audit (archives des logs), lineage (vues d'impact) et sharing (Delta Sharing).

**2-Attribution des droits socle (GRANT ...)**

- Donne la lecture/usage sur prod_governance à GRP_DBX_STEWARDS_PROD, l'accès audit (et USE CATALOG) à GRP_DBX_AUDITORS, l'exécution des fonctions abac à account users, et les droits d'écriture/création de tables sur le catalogue à GRP_DBX_SP_PIPELINES.

**3- Création des 4 tables Delta de référentiel humain (CREATE TABLE IF NOT EXISTS ... USING DELTA)**

- ref_workspaces : correspondance workspace_id / workspace_name, environnement et politique attendue.

- ref_data_owners : rattachement des Data Owners métiers, périmètres réglementaires et statuts de validation.

- ref_anomalies_registre : registre des anomalies constatées, relié à ref_catalogue_anomalies via detection_key.

- ref_plan_actions : suivi des actions correctives (P0–P3), responsables, échéances et liens vers anomaly_id.

**4- Alimentation idempotente par MERGE INTO**

- Chaque bloc compare la source à la table cible sur sa clé (workspace_id, owner_rule_id, anomaly_id, action_id) et n'insère que les lignes absentes (WHEN NOT MATCHED THEN INSERT) avec current_user() et current_timestamp().

- Comme il n'y a pas de clause WHEN MATCHED THEN UPDATE, une réexécution ne réécrase pas les validations, notes d'analystes ou statuts déjà modifiés.


## 3. Précautions à prendre

- **Ne pas ajouter WHEN MATCHED THEN UPDATE à l'aveugle :**
  Cela écraserait les saisies humaines (validation_status, status des anomalies/actions, analyst_notes).
- **Attention aux GRANT larges :**
  GRANT ... ON CATALOG prod_governance s'applique par héritage aux schémas existants et futurs ; vérifier que GRP_DBX_SP_PIPELINES ne doit pas écrire dans audit ou abac si une séparation plus stricte est exigée.
- **Cohérence des workspace_id :**
  Les identifiants 1001001, 1002002 et 1003003 sont des exemples ; remplacez-les par les vrais IDs de votre Account Console avant d'exécuter si nécessaire.
- **Dépendance detection_key :**
  ref_anomalies_registre ne déclare pas de clé étrangère SQL stricte ; sans exécuter 01_ref_catalogue_anomalies.sql ensuite, les jointures d'enrichissement afficheront des libellés par défaut.
- **Contrôle post-exécution :** lancer un SELECT COUNT(*) et un DESCRIBE HISTORY sur les 4 tables ref_*, puis archiver le query_id et le statut d'exécution dans votre dossier de suivi.

## Prochaine étape

Après validation de l'exécution de 00_socle.sql, passez à 01_ref_catalogue_anomalies.sql (étape 2/5). Souhaitez-vous les requêtes de contrôle post-exécution (SELECT / DESCRIBE HISTORY) à lancer immédiatement après le script ?
