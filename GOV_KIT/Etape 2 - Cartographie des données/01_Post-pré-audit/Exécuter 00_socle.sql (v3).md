# Post pré-audit

## Exécuter 00_socle.sql (v3)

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

Après validation de l'exécution de 00_socle.sql, passez à 01_ref_catalogue_anomalies.sql (étape 2/5). 

## Exécution du 01_ref_catalogue_anomalies.sql 

La 01_ref_catalogue_anomalies.sql est l'étape 2/5 du dispositif : il crée et alimente de manière idempotente le répertoire de référence prod_governance.registry.ref_catalogue_anomalies (25 clés detection_key), utilisé ensuite par les jointures et vues d'export pour normaliser les anomalies (ref_anomalies_registre) et leurs actions types.   

## 1. Préparation avant exécution

- **Ordre respecté :**
  Vérifier que 00_socle.sql (étape 1/5) a bien été exécuté et que le catalogue prod_governance ainsi que le schéma registry existent.

- **Droits SQL :**
  Exécuter depuis ws-auto-prod (France Central) avec une identité disposant de CREATE TABLE / MODIFY sur prod_governance.registry (ex. GRP_DBX_ADMIN_UC ou GRP_DBX_SP_PIPELINES).  

- **Alignement des clés :**
  Contrôler que les detection_key déjà présentes dans ref_anomalies_registre (notamment ANO-02, ANO-05, ANO-07) correspondent bien aux codes du catalogue afin d'éviter des lignes « non référencées » dans les vues.  

- **Warehouse / contexte :**
  Sélectionner un SQL Warehouse actif rattaché au metastore uc-metastore-france-central et vérifier l'absence de verrouillage ou de transaction concurrente sur la table cible.


## 2. Explication pas à pas de 01_ref_catalogue_anomalies.sql

**1.Création idempotente de la table Delta** (CREATE TABLE IF NOT EXISTS prod_governance.registry.ref_catalogue_anomalies ... USING DELTA)

- **Définit le schéma du référentiel :**

  Clé technique detection_key (NOT NULL), governance_category, default_severity, anomaly_type_label, typical_description, primary_risk, recommended_action, remediation_sql_template, default_workstream, is_active et colonnes de traçabilité (updated_by, updated_at).

**2.Construction du jeu source** (USING (...) AS src)

- **Agrège par UNION ALL 25 types d'anomalies répartis sur 7 familles :**

  Permissions & Sécurité, Isolation Environnements, Ownership & Identités, Documentation & Métadonnées, Parité DEV / UAT / PROD, Lignage & Exfiltration, et Rétention & Conformité.

**3.Jointure et insertion non destructive** (MERGE INTO ... ON tgt.detection_key = src.detection_key)

- Compare les clés existantes dans la table cible avec le référentiel.

- Applique uniquement WHEN NOT MATCHED THEN INSERT en renseignant is_active = TRUE, updated_by = current_user() et updated_at = current_timestamp().

- N'ayant pas de WHEN MATCHED THEN UPDATE, une réexécution n'écrase pas vos adaptations locales (libellés, sévérités ajustées, modèles SQL enrichis ou désactivation d'une règle via is_active = FALSE).

## 3. Précautions à prendre

- Ne pas ajouter WHEN MATCHED THEN UPDATE à l'aveugle : cela réinitialiserait les personnalisations faites par l'équipe Gouvernance ou le RSSI après la mise en production.
- Vérifier les placeholders dans les modèles SQL : la colonne remediation_sql_template contient des gabarits (<cat>, <sch>, <table>, <col>, GRP_DBX_...) ; ne jamais copier-coller ces modèles en production sans substitution préalable.
- Échappement des quotes et backticks : en cas d'ajout manuel de nouvelles règles dans le UNION ALL, respecter l'échappement SQL des apostrophes doublées ('') et des identifiants entre backticks.
- Gestion des évolutions futures : pour modifier une règle existante, privilégier un UPDATE ciblé sur detection_key (avec updated_by et updated_at) plutôt que de réécrire le script d'initialisation.
- Contrôle post-exécution : vérifier le volume (25 lignes attendues), l'unicité de detection_key et l'historique Delta (DESCRIBE HISTORY), puis archiver le query_id dans le dossier de suivi.

**Requêtes de contrôle immédiat après exécution de  01_ref_catalogue_anomalies.sql**
>
     SELECT COUNT(*) AS nb_regles,
            COUNT(DISTINCT detection_key) AS nb_cles_uniques,
            SUM(CASE WHEN is_active THEN 1 ELSE 0 END) AS nb_actives
     FROM prod_governance.registry.ref_catalogue_anomalies;

     DESCRIBE HISTORY prod_governance.registry.ref_catalogue_anomalies LIMIT 5;

>

## Exécution du 02_inventaire_patrimoine_c01.sql

La 02_inventaire_patrimoine_c01.sql est l'étape 3/5 de votre dispositif : elle extrait l'inventaire technique Unity Catalog (DEV, UAT, PROD) et le croise avec vos référentiels humains (ref_workspaces et ref_data_owners) via des LEFT JOIN pour ne jamais écraser les saisies métiers.

## 1. Préparation avant exécution

- **Ordre respecté :**
  Vérifier que 00_socle.sql (1/5) et 01_ref_catalogue_anomalies.sql (2/5) sont exécutés et que les contrôles d'alignement entre ref_anomalies_registre et ref_catalogue_anomalies sont propres.

- **Droits SQL :**
  Exécuter depuis ws-auto-prod (France Central) avec une identité disposant de SELECT sur system.information_schema.* et sur les tables prod_governance.registry.ref_*, ainsi que de CREATE/MODIFY sur prod_governance.registry si vous matérialisez L01_asset_inventory.

- **Catalogues exclus :**
  Vérifier le filtre WHERE catalog_name NOT IN ('system', 'samples', 'hive_metastore') afin d'éviter le bruit des catalogues système ou d'exemple.

- **Cohérence des noms :**
  Confirmer que les couches Médaillon suivent bien les préfixes bronze_*, silver_*, gold_* sur prod_manufacturing, prod_supply_chain, prod_rd_qualite et prod_governance.

  ## 2. Explication pas à pas de 01_inventaire_patrimoine_c01.sql

  
**1.Bindings Workspaces ↔ Catalogues (LEFT JOIN ref_workspaces)**

- Croise system.information_schema.catalogs, catalog_workspace_bindings et ref_workspaces pour identifier les catalogues inconnus ou non référencés.

- Signale les bindings non conformes (ex. un catalogue prod_* hors prod_governance rattaché à un workspace UAT ou DEV).

**2. Schémas & Volumes (LEFT JOIN ref_data_owners)**

- Classe les schémas par couche (Bronze, Silver, Gold, Gouvernance) et rattache les volumes UC ainsi que le Data Owner déclaré au niveau du périmètre.

**3. Tables, Vues & Résolution des Data Owners (L01_asset_inventory)**

- Extrait les objets UC (formats, propriétaires techniques, commentaires, métriques/dates de modification).

- Résout le Data Owner métier, le périmètre réglementaire et le statut de validation par priorité table > schema > catalog via LEFT JOIN ref_data_owners.

**4. Colonnes & Pré-classification de sensibilité**

- Liste colonnes et types UC tout en repérant les champs sensibles (PII/RGPD, identifiants/VIN/GPS, clés de cloisonnement comme code_usine et exigences IATF 16949).

## 3. Précautions à prendre

- **Ne pas écraser les tables ref_:**
Toutes les jointures vers ref_workspaces et ref_data_owners doivent rester des LEFT JOIN en lecture seule.

- **Vérifier les doublons de règles d'ownership :**
Si ref_data_owners contient plusieurs lignes au même niveau (catalog, schema, table), la résolution par priorité peut produire des lignes multiples sans déduplication (QUALIFY / agrégation).

- Gérer les volumes et permissions information_schema : selon les droits du compte d'exécution, certaines métadonnées de stockage ou de volumes peuvent être masquées ou vides ; vérifier les colonnes NULL avant export Excel.

- **Matérialisation vs requête :**
Si vous alimentez prod_governance.registry.L01_asset_inventory, privilégiez un MERGE ou un remplacement contrôlé de ce snapshot technique (jamais sur les tables ref_*) et archivez le query_id.

**Requêtes de contrôle immédiat après exécution**
>
     -- 1. Vérifier les bindings catalog/workspace non conformes
     SELECT catalog_name, workspace_id, workspace_name, environment, binding_check_status
     FROM prod_governance.registry.L01_asset_inventory
     WHERE binding_check_status != 'CONFORME'
     ORDER BY catalog_name, workspace_name;

     -- 2. Vérifier la couverture des Data Owners et descriptions sur les tables critiques
      SELECT catalog_name,
            COUNT(*) AS nb_objets,
            SUM(CASE WHEN business_owner = 'NON DÉCLARÉ' THEN 1 ELSE 0 END) AS sans_owner,
            SUM(CASE WHEN COALESCE(comment, '') = '' THEN 1 ELSE 0 END) AS sans_commentaire
     FROM prod_governance.registry.L01_asset_inventory
     GROUP BY catalog_name
     ORDER BY catalog_name;
>
