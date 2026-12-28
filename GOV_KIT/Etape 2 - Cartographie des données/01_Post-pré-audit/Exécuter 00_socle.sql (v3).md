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

## 4. Requêtes de contrôle pour validation
>
    --Verification de la reussite du 00_socle.sql

    SELECT COUNT(*)  
    FROM  prod_governance.registry.ref_workspaces

    --Affichage de l'historique complet
    DESCRIBE HISTORY prod_governance.registry.ref_workspaces;
>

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

## 4. Requêtes de contrôle immédiat après exécution de  01_ref_catalogue_anomalies.sql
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

  ## 2. Explication pas à pas de 02_inventaire_patrimoine_c01.sql

  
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

## 4. Requêtes de contrôle immédiat après exécution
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

## Exécution du 03_lineage_permissions_parite_c01.sql

03_lineage_permissions_parite_c01.sql est l'étape 4/5 de votre dispositif : elle croise l'usage réel (lignage et jobs sur 30 jours), les droits effectifs Unity Catalog et la parité structurelle DEV / UAT / PROD afin d'alimenter les preuves d'audit et la qualification des anomalies.

## 1. Préparation avant exécution

- **Ordre respecté :**
  Vérifier que 00_socle.sql (1/5), 01_ref_catalogue_anomalies.sql (2/5) et 01_inventaire_patrimoine_c01.sql (3/5) sont exécutés et que prod_governance.registry.ref_data_owners est accessible.

- **System schemas actifs :**
  Confirmer l'accès en lecture à system.access.table_lineage, system.lakeflow.jobs et system.information_schema.* (catalog_privileges, schema_privileges, table_privileges, tables) depuis ws-auto-prod (France Central).

- **Contexte d'exécution :**
  Utiliser un SQL Warehouse actif rattaché au metastore uc-metastore-france-central et vérifier la fenêtre temporelle (30 DAYS) si vous souhaitez élargir l'analyse de lignage.

- **Périmètre des catalogues :**

  Vérifier que les conventions de nommage dev_*, uat_* et prod_* (hors prod_governance / *governance*) couvrent bien vos domaines (manufacturing, supply_chain, rd_qualite).

## 2. Explication pas à pas de 03_lineage_permissions_parite_c01.sql

- **Bloc 1 — Lignage & Jobs (30 derniers jours)**

 - Joint system.access.table_lineage à system.lakeflow.jobs sur l'identifiant de job et à prod_governance.registry.ref_data_owners via un LEFT JOIN (priorité au niveau schéma si défini, sinon catalogue).

 - Agrège le volume d'exécutions (runs_30d) et la date du dernier événement, tout en qualifiant les écarts (ANOMALIE (Export manuel) si identité humaine sans table cible UC, ANOMALIE (Run As User Humain) si run_as_user_name commence par user.).

- **Bloc 2 — Permissions effectives Unity Catalog**

 - Consolide par UNION ALL les privilèges CATALOG, SCHEMA et TABLE sur prod_%, en conservant grantee, privilege_type et inherited_from pour auditer les héritages et droits directs.

- **Bloc 3 — Parité DEV / UAT / PROD**

 - Normalise le nom de domaine en retirant le préfixe dev_, uat_ ou prod_ et pivote le type d'objet (in_dev, in_uat, in_prod) par (domain_name, table_schema, table_name).

 - Filtre les tables absentes dans au moins un environnement (IS NULL) pour repérer les créations directes en production ou les oublis de promotion.

## 3. Précautions à prendre

- **Limites de system.access.table_lineage :**
  Certains exports externes (téléchargements locaux, connecteurs tiers hors UC) n'apparaissent pas toujours avec une cible explicite ; traiter EXPORT_EXTERNE comme un signal à corroborer avec les logs d'audit.

- **Jointure ref_data_owners et multiplicité :**

   Si plusieurs règles ref_data_owners matchent un même couple (catalog_name, schema_name), le LEFT JOIN peut dupliquer des lignes ; prévoir un QUALIFY ou une table de résolution dédupliquée si vous matérialisez le résultat.

- **Format de run_as_user_name :**
  Le filtre LIKE 'user.%' doit être adapté si vos identités nominatives utilisent le format email (%@%) ou un autre préfixe Entra ID.

- **Parité et catalogues partagés :**
  La requête exclut *governance* ; si vous avez des catalogues de référence transverses non préfixés par dev_/uat_/prod_, ils n'apparaîtront pas dans l'écart de parité.

- **Archivage des preuves :**
  Exporter les 3 jeux de résultats avec horodatage et query_id dans votre dossier d'audit avant de passer à l'étape finale.

## 4. Requêtes de contrôle immédiat après exécution
  >
      -- 1. Résumé des anomalies de jobs / exports sur 30 jours
     SELECT job_compliance_status,
            COUNT(*) AS nb_flux,
            SUM(runs_30d) AS total_runs_30d
     FROM (
      -- Reprendre le bloc 1 en sous-requête ou vue matérialisée
       SELECT CASE
                WHEN j.run_as_user_name LIKE 'user.%' AND l.target_table_full_name IS NULL THEN 'ANOMALIE (Export manuel)'
                WHEN j.run_as_user_name LIKE 'user.%' THEN 'ANOMALIE (Run As User Humain)'
                ELSE 'CONFORME'
              END AS job_compliance_status,
              COUNT(*) AS runs_30d
        FROM system.access.table_lineage l
      LEFT JOIN system.lakeflow.jobs j
         ON l.entity_id = CAST(j.job_id AS STRING)
       WHERE l.event_date >= current_date() - INTERVAL 30 DAYS
         AND (l.source_table_full_name LIKE 'prod_%' OR l.target_table_full_name LIKE 'prod_%')
       GROUP BY ALL
     )
     GROUP BY job_compliance_status
     ORDER BY total_runs_30d DESC;

     -- 2. Contrôle rapide des privilèges ouverts ou nominatifs sur prod_%
     SELECT securable_type, object_path, grantee, privilege_type
     FROM (
       SELECT 'CATALOG' AS securable_type, catalog_name AS object_path, grantee, privilege_type
       FROM system.information_schema.catalog_privileges WHERE catalog_name LIKE 'prod_%'
       UNION ALL
       SELECT 'SCHEMA', CONCAT(catalog_name, '.', schema_name), grantee, privilege_type
       FROM system.information_schema.schema_privileges WHERE catalog_name LIKE 'prod_%'
       UNION ALL
       SELECT 'TABLE', CONCAT(table_catalog, '.', table_schema, '.', table_name), grantee, privilege_type
       FROM system.information_schema.table_privileges WHERE table_catalog LIKE 'prod_%'
     )
     WHERE grantee = 'account users' OR grantee LIKE '%@%'
     ORDER BY securable_type, object_path, grantee;
  >

## Exécution du 04_vues_export_c01.sql (v3)
04_vues_export_c01.sql (v3) est l'étape 5/5 du dispositif : elle publie les vues consolidées qui servent d'interface unique pour le comité Data Owners, le suivi des remédiations et l'export vers le classeur Excel (L01_Data_Asset_Inventory_Gouvernance_UC_Auto_v3.xlsx).

## 1. Préparation avant exécution

- **Ordre respecté :** vérifier que 00_socle.sql (1/5), 01_ref_catalogue_anomalies.sql (2/5), 01_inventaire_patrimoine_c01.sql (3/5) et 02_lineage_permissions_parite_c01.sql (4/5) sont exécutés.
- **Objets requis :** confirmer l'existence de ref_data_owners, ref_anomalies_registre, ref_plan_actions, ref_catalogue_anomalies et L01_asset_inventory dans prod_governance.registry, ainsi que l'accès en lecture aux vues système system.access.table_lineage et system.lakeflow.jobs.
- **Droits SQL :** exécuter depuis ws-auto-prod (France Central) avec une identité disposant de CREATE VIEW sur prod_governance.registry et prod_governance.lineage.
- **Cohérence des noms :** vérifier que le script crée bien prod_governance.lineage.v_impact_tables_critiques (l'en-tête du fichier conserve l'ancien nom 03_vues_export_c01.sql en commentaire).

## 2. Explication pas à pas de 04_vues_export_c01.sql

- v_synthese_domaine_c01 (prod_governance.registry)
  - Agrège par catalogue les Data Owners de niveau catalogue (cat_owners), les volumes d'inventaire (inv_stats sur L01_asset_inventory) et les anomalies ouvertes (anom_stats hors CLOS).
  - Retourne un tableau de bord par domaine pour préparer le comité C01 (schémas, tables/vues, tables critiques, anomalies ouvertes, owner, statut et date de validation).

- v_anomalies_et_actions_c01 (prod_governance.registry)
  - Effectue un double LEFT JOIN : ref_anomalies_registre → ref_catalogue_anomalies (sur detection_key) → ref_plan_actions (sur linked_anomaly_id).
  - Utilise COALESCE pour privilégier les saisies humaines/spécifiques tout en complétant automatiquement les libellés, sévérités, risques, actions et modèles SQL absents, puis trie par criticité.

- v_impact_tables_critiques (prod_governance.lineage)
  - Filtre L01_asset_inventory sur criticality_level = 'CRITIQUE' et le croise avec system.access.table_lineage (30 jours) et system.lakeflow.jobs.
  - Identifie les jobs, identités run_as_user_name, exports hors UC (EXPORT_EXTERNE) et volumes d'exécution associés aux tables critiques.
     
## 3. Précautions à prendre

- Classification heuristique dans v_synthese_domaine_c01 : anom_stats rattache les anomalies au catalogue par motif LIKE sur impacted_asset (et ws-auto-uat vers prod_manufacturing) ; vérifier qu'aucune anomalie transverse ou multi-catalogues ne tombe dans AUTRE.
- Multiplication des lignes sur v_anomalies_et_actions_c01 : si une anomalie a plusieurs actions dans ref_plan_actions, elle apparaît sur plusieurs lignes (utile pour le suivi d'actions, à agréger côté BI/Excel pour un comptage d'anomalies).
-  Dépendance au schéma de L01_asset_inventory : v_impact_tables_critiques suppose la présence des colonnes criticality_level et sensitivity_class ; en cas d'écart de schéma, la création échouera.
-  Contrôle des droits de consultation : vérifier après création que GRP_DBX_STEWARDS_PROD et GRP_DBX_AUDITORS ont bien SELECT sur les vues exposées (les vues s'évaluent avec les droits de lecture sous-jacents selon la configuration UC).
-  Archivage de fin de cycle : conserver les query_id de création des 3 vues et un premier export de contrôle pour alimenter le classeur Excel v3.
-
## 4. Requêtes de contrôle immédiat après exécution

>
     -- 1. Synthèse par domaine / catalogue
     SELECT * FROM prod_governance.registry.v_synthese_domaine_c01;

     -- 2. Contrôle des anomalies non référencées ou sans plan d'action
     SELECT anomaly_id, detection_key, anomaly_type_label, severity, action_id, action_status
     FROM prod_governance.registry.v_anomalies_et_actions_c01
     WHERE anomaly_type_label = 'Non référencé' OR action_id IS NULL;

     -- 3. Top impacts sur tables critiques (30 jours)
     SELECT catalog_name, schema_name, object_name, job_name, run_as_identity, target_table, SUM(runs_30d) AS runs_30d
     FROM prod_governance.lineage.v_impact_tables_critiques
     GROUP BY ALL
     ORDER BY runs_30d DESC
     LIMIT 20;
>
