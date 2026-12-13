-- ============================================================================
-- ref_catalogue_anomalies.sql
-- Référentiel des types d'anomalies Unity Catalog & Gouvernance Azure Databricks
-- Contexte : ETI Industrielle Automobile (RGPD, IATF 16949, Multi-workspaces)
-- Catalogue cible : prod_governance.registry
-- Idempotent (CREATE TABLE IF NOT EXISTS + MERGE INTO WHEN NOT MATCHED)
-- Ordre d'exécution : 2/5
-- ============================================================================

CREATE TABLE IF NOT EXISTS prod_governance.registry.ref_catalogue_anomalies (
    detection_key STRING NOT NULL,
    governance_category STRING NOT NULL,
    default_severity STRING NOT NULL,
    anomaly_type_label STRING NOT NULL,
    typical_description STRING NOT NULL,
    primary_risk STRING NOT NULL,
    recommended_action STRING NOT NULL,
    remediation_sql_template STRING,
    default_workstream STRING,
    is_active BOOLEAN,
    updated_by STRING,
    updated_at TIMESTAMP
) USING DELTA
COMMENT 'Référentiel normalisé des types d anomalies fréquentes Unity Catalog et actions correctives types';

MERGE INTO prod_governance.registry.ref_catalogue_anomalies AS tgt
USING (
    -- 1. Permissions, Sécurité & Contrôle d'Accès
    SELECT 'ANO_PUBLIC_SELECT' AS detection_key, 'Permissions & Sécurité' AS governance_category, 'CRITIQUE' AS default_severity,
           'Accès SELECT ouvert à account users' AS anomaly_type_label,
           'Privilège SELECT ou ALL PRIVILEGES accordé à account users sur un catalogue, schéma ou table sensible/PII.' AS typical_description,
           'Violation RGPD (Art. 5 & 32), accès non autorisé aux données RH/clients/fournisseurs.' AS primary_risk,
           'Révoquer le privilège à account users et restreindre au groupe Entra ID cible.' AS recommended_action,
           'REVOKE SELECT ON SCHEMA <cat>.<sch> FROM `account users`;' AS remediation_sql_template, 'C01 / C03' AS default_workstream
    UNION ALL
    SELECT 'ANO_DIRECT_USER_GRANT', 'Permissions & Sécurité', 'HAUTE',
           'Privilège accordé en direct à un utilisateur',
           'Privilège accordé directement à un compte nominatif (user.prenom.nom@...) au lieu d un groupe SCIM Entra ID (GRP_DBX_*).',
           'Perte de contrôle lors des mutations/départs et dérive des droits.',
           'Révoquer le droit direct et réattribuer via le groupe Entra ID correspondant.',
           'REVOKE <priv> ON TABLE <table> FROM `user@...`; GRANT <priv> ON TABLE <table> TO `GRP_DBX_...`;', 'C01'
    UNION ALL
    SELECT 'ANO_EXCESSIVE_ADMIN', 'Permissions & Sécurité', 'CRITIQUE',
           'Droits d écriture ou admin excessifs en PROD',
           'Utilisateurs métiers ou Data Engineers ayant ALL PRIVILEGES ou MODIFY/CREATE sur la production.',
           'Modification ou suppression accidentelle de données certifiées IATF 16949.',
           'Révoquer les droits d écriture aux humains et réserver au Service Principal GRP_DBX_SP_PIPELINES.',
           'REVOKE MODIFY, CREATE TABLE ON SCHEMA <cat>.<sch> FROM `GRP_DBX_...`;', 'C01'
    UNION ALL
    SELECT 'ANO_MISSING_RLS', 'Permissions & Sécurité', 'HAUTE',
           'Absence de Row Filter (RLS) inter-usines',
           'Accès accordé à des groupes locaux (ex: BRON, DOUAI) sur une table multi-sites sans filtre de ligne.',
           'Rupture du cloisonnement des données entre usines.',
           'Déployer une fonction de filtre de ligne ABAC dans prod_governance.abac et l attacher sur code_usine.',
           'ALTER TABLE <table> SET ROW FILTER prod_governance.abac.fn_rls_site ON (code_usine);', 'C03'
    UNION ALL
    SELECT 'ANO_MISSING_MASK_PII', 'Permissions & Sécurité', 'CRITIQUE',
           'Absence de Column Mask sur données PII',
           'Colonnes PII (matricule, email, telephone, iban, vin, gps) lisibles en clair par des groupes non habilités.',
           'Fuite de données personnelles (RGPD).',
           'Attacher une fonction de masquage ABAC sur les colonnes sensibles.',
           'ALTER TABLE <table> ALTER COLUMN <col> SET MASK prod_governance.abac.fn_mask_pii;', 'C03'

    -- 2. Isolation des Environnements & Workspace Bindings
    UNION ALL
    SELECT 'ANO_UAT_PROD_BINDING', 'Isolation Environnements', 'CRITIQUE',
           'Binding PROD vers workspace non-prod (UAT/DEV)',
           'Catalogue prod_* lié (READ_ONLY ou READ_WRITE) à ws-auto-uat ou ws-auto-dev.',
           'Exposition de données de production/PII dans des environnements de test (RGPD).',
           'Retirer le workspace binding non-prod et utiliser des données anonymisées en UAT/DEV.',
           'Workspace Binding UI/API : retirer ws-auto-uat / ws-auto-dev du catalogue prod_*', 'C01'
    UNION ALL
    SELECT 'ANO_OPEN_ISOLATION', 'Isolation Environnements', 'HAUTE',
           'Catalogue en mode OPEN',
           'Catalogue configuré en mode OPEN au lieu de ISOLATED dans le metastore.',
           'Accessible par erreur depuis tout nouveau workspace rattaché au metastore.',
           'Basculer le catalogue en mode ISOLATED et déclarer les bindings explicites.',
           'ALTER CATALOG <cat> SET ISOLATION MODE ISOLATED;', 'C01'
    UNION ALL
    SELECT 'ANO_CROSS_ENV_READ', 'Isolation Environnements', 'MOYENNE',
           'Lecture inter-environnements (PROD lit DEV/UAT)',
           'Job ou notebook de PROD lisant une table d un catalogue dev_* ou uat_*.',
           'Pollution des KPI officiels par des données de test.',
           'Corriger le pipeline pour pointer exclusivement vers prod_* et bloquer les bindings croisés.',
           'Mettre à jour les références dans le job / pipeline DLT', 'C01 / C02'

    -- 3. Ownership, Identités & Exécution des Jobs
    UNION ALL
    SELECT 'ANO_USER_OWNER', 'Ownership & Identités', 'HAUTE',
           'Actif détenu par un compte nominatif',
           'Catalogue, schéma, table ou volume détenu par un utilisateur individuel (user.*).',
           'Rupture d exploitation et blocage de gouvernance en cas de départ.',
           'Transférer la propriété vers le groupe Entra ID approprié (Stewards ou Data Engineers).',
           'ALTER TABLE <cat>.<sch>.<tbl> SET OWNER TO `GRP_DBX_STEWARDS_PROD`;', 'C01'
    UNION ALL
    SELECT 'ANO_JOB_RUN_AS_USER', 'Ownership & Identités', 'HAUTE',
           'Job de PROD exécuté sous identité humaine',
           'Job Lakeflow / Workflow exécuté avec run_as_user_name = user.* au lieu d un Service Principal.',
           'Échec du job à la désactivation du compte Entra ID et mauvaise traçabilité d audit.',
           'Reconfigurer le paramètre Run as du job sur un Service Principal dédié (sp-etl-*-prod).',
           'API/UI Workflows : remplacer run_as_user_name par sp-etl-*-prod', 'C01 / C02'
    UNION ALL
    SELECT 'ANO_ORPHAN_SP', 'Ownership & Identités', 'MOYENNE',
           'Service Principal orphelin ou inactif',
           'Service Principal possédant des droits larges sans être rattaché à un job actif.',
           'Surface d attaque inutile.',
           'Révoquer les droits et désactiver le Service Principal après vérification dans system.lakeflow.jobs.',
           'REVOKE ALL PRIVILEGES ON CATALOG <cat> FROM `<sp_id>`;', 'C01'

    -- 4. Documentation, Métadonnées & Classification
    UNION ALL
    SELECT 'ANO_MISSING_DESC_TABLE', 'Documentation & Métadonnées', 'HAUTE',
           'Table ou vue critique sans description',
           'Table ou vue sans commentaire (COMMENT vide) dans Unity Catalog.',
           'Impossibilité de documenter la finalité métier (Registre RGPD Art. 30).',
           'Renseigner la description métier, la source et la finalité de la table.',
           'COMMENT ON TABLE <cat>.<sch>.<tbl> IS ''Description métier + source + finalité'';', 'C01 / C02'
    UNION ALL
    SELECT 'ANO_MISSING_DESC_COL', 'Documentation & Métadonnées', 'MOYENNE',
           'Colonne sensible sans commentaire',
           'Colonne PII, VIN ou cote de sécurité IATF sans commentaire explicite.',
           'Erreurs d interprétation métier et oubli lors du tagging ABAC.',
           'Compléter le commentaire SQL sur la colonne.',
           'ALTER TABLE <cat>.<sch>.<tbl> ALTER COLUMN <col> COMMENT ''...'';', 'C02'
    UNION ALL
    SELECT 'ANO_MISSING_DATA_OWNER', 'Documentation & Métadonnées', 'HAUTE',
           'Data Owner métier non déclaré',
           'Table ou schéma absent de ref_data_owners (business_owner = NON DÉCLARÉ).',
           'Aucune responsabilité métier pour arbitrer les accès ou la rétention.',
           'Ajouter la règle dans prod_governance.registry.ref_data_owners après validation comité.',
           'MERGE INTO prod_governance.registry.ref_data_owners ...', 'C01'
    UNION ALL
    SELECT 'ANO_MISSING_UC_TAGS', 'Documentation & Métadonnées', 'HAUTE',
           'Tags Unity Catalog manquants',
           'Table PII ou IATF 16949 sans tags UC (pii_type, retention, criticality, site_usine).',
           'Les politiques ABAC dynamiques ne s appliquent pas automatiquement.',
           'Appliquer les tags normalisés Unity Catalog au niveau table ou colonne.',
           'ALTER TABLE <table> ALTER COLUMN <col> SET TAGS (''pii_type'' = ''vin'');', 'C03'

    -- 5. Parité DEV / UAT / PROD & Qualité Structurelle
    UNION ALL
    SELECT 'ANO_PROD_ONLY_TABLE', 'Parité DEV / UAT / PROD', 'HAUTE',
           'Table présente uniquement en PROD',
           'Table créée directement en PROD sans équivalent en DEV ni en UAT.',
           'Impossible de tester les évolutions, migrations ou règles ABAC avant déploiement.',
           'Versionner le DDL dans prod_governance.registry et déployer en DEV/UAT via DABs.',
           'Bundle DABs / script DDL versionné dans prod_governance.registry', 'C02'
    UNION ALL
    SELECT 'ANO_SCHEMA_DRIFT', 'Parité DEV / UAT / PROD', 'MOYENNE',
           'Dérive de schéma inter-environnements',
           'Colonnes ou types de données divergents entre dev_*, uat_* et prod_* pour une même table.',
           'Échecs de déploiement ou erreurs silencieuses lors des promotions.',
           'Aligner les schémas via des scripts de migration versionnés (CI/CD).',
           'ALTER TABLE <cat>.<sch>.<tbl> ADD COLUMN ...;', 'C02'
    UNION ALL
    SELECT 'ANO_LEGACY_PARQUET', 'Parité DEV / UAT / PROD', 'MOYENNE',
           'Table externe au format legacy (non Delta)',
           'Table EXTERNAL au format PARQUET, CSV ou JSON au lieu de DELTA.',
           'Pas de transactions ACID, ni Time Travel, ni gestion fine de rétention/audit.',
           'Convertir en table Delta ou recréer en table MANAGED DELTA puis archiver la source.',
           'CONVERT TO DELTA parquet.`<path>`;', 'C02 / C04'
    UNION ALL
    SELECT 'ANO_UNMANAGED_LOCATION', 'Parité DEV / UAT / PROD', 'HAUTE',
           'Emplacement ADLS non gouverné',
           'Table EXTERNAL pointant vers un chemin ADLS hors container gouverné du domaine.',
           'Risque de suppression directe sur le stockage en contournant Unity Catalog.',
           'Migrer vers un External Location gouverné par UC et verrouiller le RBAC ADLS.',
           'Migration vers External Location UC + restriction RBAC ADLS', 'C02'

    -- 6. Lignage, Exfiltration & Delta Sharing
    UNION ALL
    SELECT 'ANO_EXPORT_HORS_UC', 'Lignage & Exfiltration', 'CRITIQUE',
           'Export manuel hors Unity Catalog',
           'Notebook ad-hoc ou requête exportant des données sensibles/VIN en CSV/Excel hors UC (ex: SharePoint).',
           'Perte totale de traçabilité d accès et fuite de données OEM/RGPD.',
           'Supprimer l export manuel et exposer une vue sécurisée via Delta Sharing.',
           'CREATE SHARE <share_name>; ALTER SHARE <share_name> ADD TABLE prod_governance.sharing.<vue>;', 'C05 / C06'
    UNION ALL
    SELECT 'ANO_UNTRACKED_PIPELINE', 'Lignage & Exfiltration', 'MOYENNE',
           'Alimentation manuelle sans Job orchestré',
           'Table gold_* alimentée par un notebook lancé manuellement sans Job Lakeflow/Workflow.',
           'Absence d ordonnancement, d alerting et de reproductibilité.',
           'Encapsuler le traitement dans un Job Databricks / DLT exécuté par un Service Principal.',
           'Création Workflow Databricks / Pipeline DLT sous Service Principal', 'C02'
    UNION ALL
    SELECT 'ANO_STALE_TABLE', 'Lignage & Exfiltration', 'BASSE',
           'Table critique obsolète / non rafraîchie',
           'Table critique ou gold_* non modifiée depuis un délai anormal (> 30j pour un flux quotidien).',
           'Décisions métier prises sur des données obsolètes.',
           'Vérifier le statut du job dans system.lakeflow.jobs et activer une alerte de fraîcheur.',
           'Data Quality Monitoring / Alerte fraîcheur SQL', 'C05'

    -- 7. Rétention, Conformité Légale & Hygiène
    UNION ALL
    SELECT 'ANO_MISSING_RETENTION_IATF', 'Rétention & Conformité', 'CRITIQUE',
           'Rétention légale IATF 16949 manquante',
           'Table de traçabilité pièces de sécurité / homologation sans rétention légale (10 à 15 ans).',
           'Non-conformité audit IATF 16949 ou incapacité lors d un rappel constructeur OEM.',
           'Configurer les propriétés Delta de rétention et verrouiller DELETE/DROP accidentels.',
           'ALTER TABLE <table> SET TBLPROPERTIES (''delta.deletedFileRetentionDuration'' = ''interval 365 days'');', 'C04'
    UNION ALL
    SELECT 'ANO_OVER_RETENTION_RGPD', 'Rétention & Conformité', 'HAUTE',
           'Conservation excessive de données PII (RGPD)',
           'Données personnelles (badges, contacts fournisseurs, VIN/GPS test) conservées au-delà de la durée légale.',
           'Sanction RGPD (principe de limitation de la conservation, Art. 5).',
           'Planifier un job de purge/anonymisation automatique + VACUUM selon le registre de rétention.',
           'DELETE FROM <table> WHERE <date_col> < current_date() - INTERVAL <X> MONTHS; VACUUM <table>;', 'C04'
    UNION ALL
    SELECT 'ANO_ORPHAN_TABLE', 'Rétention & Conformité', 'BASSE',
           'Table orpheline / inutilisée',
           'Table bronze_* ou temporaire jamais lue depuis > 90 jours (system.access.table_lineage).',
           'Coûts de stockage cloud inutiles et bruit dans le catalogue.',
           'Confirmer l obsolescence avec le Data Owner, archiver puis supprimer après préavis.',
           'DROP TABLE IF EXISTS <cat>.<sch>.<tbl>;', 'C04'
) AS src
ON tgt.detection_key = src.detection_key
WHEN NOT MATCHED THEN INSERT (
    detection_key, governance_category, default_severity, anomaly_type_label,
    typical_description, primary_risk, recommended_action, remediation_sql_template,
    default_workstream, is_active, updated_by, updated_at
) VALUES (
    src.detection_key, src.governance_category, src.default_severity, src.anomaly_type_label,
    src.typical_description, src.primary_risk, src.recommended_action, src.remediation_sql_template,
    src.default_workstream, TRUE, current_user(), current_timestamp()
);
