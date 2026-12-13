Voici la checklist opérationnelle mise à jour pour le **livrable L01 – Data Asset Inventory (Chantier C01)**, intégrant l'ensemble des éléments actés : le socle 00_socle.sql avec les 4 tables de référentiel humain alimentées par MERGE INTO (sans L01_lineage_jobs), les jointures LEFT JOIN dans les requêtes d'extraction et vues d'export, l'évolution non destructive des référentiels dans le temps (UPDATE + Delta Time Travel), le support de validation des Data Owners et la génération du classeur Excel consolidé.

# Phase 1 : Prérequis, Socle & Référentiels Humains (00_socle.sql)

**Étape 1 — Activer les System Schemas au niveau du Metastore :** 

Faire activer par l'Administrateur de Compte les schémas access, lakeflow, query et compute sur le metastore (région France Central).

**Étape 2 — Exécuter `00_socle.sql` (catalogue, schémas, droits & tables de référence) :** 

Créer prod_governance et les 5 schémas (registry, abac, audit, lineage, sharing), appliquer les GRANT de base, créer les 4 tables de référentiel humain (ref_workspaces, ref_data_owners, ref_anomalies_registre, ref_plan_actions) sans L01_lineage_jobs, et les alimenter de manière idempotente via MERGE INTO (WHEN NOT MATCHED THEN INSERT).

**Étape 3 — Sécuriser l'évolution des référentiels dans le temps :** 

Vérifier que les droits d'écriture sont limités aux rôles appropriés (GRP_DBX_ADMIN_UC / GRP_DBX_STEWARDS_PROD), que les jobs d'extraction ne réécrasent pas les saisies humaines, et que DESCRIBE HISTORY permet de tracer chaque mise à jour (updated_by, updated_at).  

# Phase 2 : Extraction Technique & Jointures avec les Référentiels (01 & 02)

**Étape 4 — Vérifier les 3 Workspaces & leurs bindings (`01_inventaire_patrimoine_c01.sql`) :** 

Contrôler ws-auto-dev, ws-auto-uat et ws-auto-prod rattachés au metastore, et enrichir les bindings avec LEFT JOIN ref_workspaces pour repérer les bindings non conformes (ex. prod_manufacturing en READ_ONLY sur ws-auto-uat).  

**Étape 5 — Lister les schémas et volumes UC (`01_inventaire_patrimoine_c01.sql`) :** 

Extraire les schémas des couches Médaillon (bronze_*, silver_*, gold_*) et de gouvernance ainsi que les volumes UC, en rattachant le Data Owner via LEFT JOIN ref_data_owners.   

**Étape 6 — Extraire les tables, vues, métriques et résoudre les Data Owners (`01_inventaire_patrimoine_c01.sql`) :** 

Alimenter **`prod_governance.registry.L01_asset_inventory`** avec les tables/vues, formats, propriétaires UC, commentaires, volumétries/lignes et dates de modification, en résolvant le Data Owner métier, le périmètre réglementaire et le statut de validation par LEFT JOIN ref_data_owners (table > schema > catalog).   

**Étape 7 — Extraire les colonnes et pré-classifier la sensibilité (`01_inventaire_patrimoine_c01.sql`) :** 

Lister les colonnes et types UC tout en repérant les champs PII / RGPD, les champs IATF 16949 / traçabilité 15 ans et les clés de cloisonnement (code_usine).   

**Étape 8 — Rapprocher le lignage et les jobs de production (`02_lineage_permissions_parite_c01.sql`) :** 

Interroger **`system.access.table_lineage`** joint à **`system.lakeflow.jobs`** (sur 30 jours) et à **`ref_data_owners`** via LEFT JOIN pour identifier les jobs consommant les tables critiques, les exécutions sous identité nominative (user.*) et les exports hors UC.   

**Étape 9 — Auditer les permissions effectives et la parité DEV / UAT / PROD (`02_lineage_permissions_parite_c01.sql`) :** 

Extraire les privilèges (catalog_privileges, schema_privileges, table_privileges) et exécuter la requête comparative DEV / UAT / PROD afin de détecter les tables manquantes, dérives de colonnes ou créations directes en production.   

# Phase 3 : Consolidation, Vues d'Export & Mise à Jour des Saisies Humaines

**Étape 10 — Déployer les vues d'export et d'impact (`03_vues_export_c01.sql`) :** 

Créer ou mettre à jour **`v_synthese_domaine_c01`**, **`v_anomalies_et_actions_c01`** et **`v_impact_tables_critiques`** à l'aide de LEFT JOIN vers les référentiels (**`ref_data_owners`**, **`ref_anomalies_registre`**, **`ref_plan_actions`**) et les tables d'inventaire/lignage.   

**Étape 11 — Qualifier les anomalies et le plan d'actions dans les tables ref_ :** 

Renseigner ou mettre à jour **`ref_anomalies_registre`** et **`ref_plan_actions`** avec la sévérité, les risques RGPD / IATF 16949, les priorités (P0 à P3), les commandes SQL/livrables, les responsables, les échéances et les notes d'analyse.   

**Étape 12 — Générer / mettre à jour le classeur Excel consolidé (L01_Data_Asset_Inventory_Gouvernance_UC_Auto_v2.xlsx) :**

Rafraîchir les onglets (01 à 11) à partir des requêtes et vues, avec la requête affichée sur chaque onglet, la mise en gras/couleur des cellules clés et la documentation des référentiels dans 11_Référentiels_Humains.   

# Phase 4 : Remédiations P0, Comité Data Owners & Clôture L01

**Étape 13 — Exécuter les actions correctives P0 immédiates :** 

Traiter en priorité ACT-01 (révocation de SELECT à account users sur prod_manufacturing.bronze_mes) et ACT-02 (suppression du binding READ_ONLY de ws-auto-uat vers prod_manufacturing).   

**Étape 14 — Animer la revue de validation avec le support Data Owners :** 

Présenter la synthèse chiffrée, les tables critiques et les écarts à M. Laurent Moreau (prod_manufacturing), Mme Claire Lefèvre (prod_supply_chain) et M. Henri Delacroix (prod_rd_qualite et silver_qualite), puis recueillir leurs décisions (VALIDE, VALIDE_AVEC_RESERVES ou EN_ATTENTE) et réserves.   

**Étape 15 — Enregistrer les validations et mettre à jour les statuts via UPDATE :** 

Mettre à jour **`ref_data_owners`** (validation_status, validation_date, updated_by, updated_at), ainsi que **`ref_anomalies_registre`** et **`ref_plan_actions`** pour les éléments traités, sans réécraser les saisies existantes.   

**Étape 16 — Archiver la livraison L01 et préparer le suivi continu :** 

Archiver le classeur Excel validé, vérifier les vues **`v_synthese_domaine_c01`** et **`v_anomalies_et_actions_c01`**, planifier les mises à jour périodiques des référentiels et engager le chantier C02.
