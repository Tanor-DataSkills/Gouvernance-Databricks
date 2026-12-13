Voici la checklist pas à pas mise à jour jusqu'à la livraison de L01 – Data Asset Inventory (Chantier C01), intégrant les référentiels humains (ref_*), la lecture directe des tables système (system.access.table_lineage et system.lakeflow.jobs).  

## Phase 1 : Socle prod_governance & Référentiels Humains (00_socle.sql)

**Étape 1 — Activer les System Schemas au niveau du Metastore :** 

Faire activer access, lakeflow, query et compute sur uc-metastore-france-central via l'API system schemas par l'Administrateur de Compte.

**Étape 2 — Exécuter 00_socle.sql (sans table L01_lineage_jobs) :**

Créer prod_governance, les 5 schémas (registry, abac, audit, lineage, sharing), les droits de base, ainsi que les 4 tables de référentiel humain (ref_workspaces, ref_data_owners, ref_anomalies_registre, ref_plan_actions) alimentées par MERGE INTO

**Étape 3 — Compléter ou ajuster les référentiels humains initiaux :**

Vérifier les correspondances workspace_id, les Data Owners métiers (M. Laurent Moreau, Mme Claire Lefèvre, M. Henri Delacroix, CDO), les anomalies (ANO-01 à ANO-08) et les actions (ACT-01 à ACT-08) dans les tables ref_* afin d'éviter toute ressaisie lors des runs suivants   

## Phase 2 : Extraction Technique & Résolution par LEFT JOIN (01_inventaire_patrimoine_c01.sql)

**Étape 4 — Contrôler les 3 Workspaces et leurs Bindings :**

Exécuter la requête sur catalogs + catalog_workspace_bindings avec LEFT JOIN ref_workspaces pour vérifier ws-auto-dev (1001001), ws-auto-uat (1002002) et ws-auto-prod (1003003)

**Étape 5 — Inventorier les schémas et Volumes UC :**

Exécuter la requête sur schemata + volumes avec LEFT JOIN ref_data_owners pour cartographier les couches Médaillon (bronze_*, silver_*, gold_*), les schémas de gouvernance et les volumes externes ADLS Gen2

**Étape 6 — Extraire les tables, vues et métriques dans L01_asset_inventory :**

Alimenter prod_governance.registry.L01_asset_inventory via system.information_schema.tables et LEFT JOIN vers ref_data_owners (résolution table > schema > catalog), puis enrichir la volumétrie (size_gb, estimated_rows) via DESCRIBE DETAIL et le Delta Log

**Étape 7 — Identifier les écarts de propriété, description et criticité :**

Repérer les tables sans commentaire (comment vide), sans Data Owner déclaré (NON DÉCLARÉ), détenues par un compte nominatif (user.*) ou en format legacy (PARQUET), et qualifier la criticité RGPD / IATF 16949

**Étape 8 — Extraire les colonnes et pré-classifier la sensibilité :**

Exécuter la requête sur system.information_schema.columns pour lister les colonnes, types, nullabilité et détecter les champs PII (matricule, nom_prenom, email, telephone, iban, vin, gps), sécurité IATF 16949 et clés RLS (code_usine)

## Phase 3 : Lignage Direct, Permissions & Parité DEV/UAT/PROD (02_lineage_permissions_parite_c01.sql)

**Étape 9 — Rapprocher les tables et les jobs via les tables système :**

Exécuter directement la jointure entre system.access.table_lineage et system.lakeflow.jobs (sur 30 jours) avec LEFT JOIN ref_data_owners, sans passer par L01_lineage_jobs, afin d'identifier les jobs consommant les tables critiques, les exécutions sous identité humaine (user.*) et les exports hors UC

**Étape 10 — Auditer les permissions effectives Unity Catalog :**

Extraire les droits via catalog_privileges, schema_privileges et table_privileges pour contrôler l'application du moindre privilège par groupe Entra ID (GRP_DBX_*) et détecter les accès trop larges (account users) ou nominatifs

**Étape 11 — Vérifier la parité structurelle DEV / UAT / PROD :**

Exécuter la requête comparative sur system.information_schema.tables pour isoler les tables absentes en DEV/UAT, créées directement en PROD ou présentant une dérive de schéma

## Phase 4 : Vues d'Export, Classeur Excel, Remédiation P0 & Validation (03_vues_export_c01.sql)

**Étape 12 — Déployer et interroger les vues consolidées (03_vues_export_c01.sql) **

Créer/mettre à jour v_synthese_domaine_c01, v_anomalies_et_actions_c01 et v_impact_tables_critiques (en veillant à ce que v_impact_tables_critiques interroge L01_asset_inventory joint à system.access.table_lineage et system.lakeflow.jobs)   

**Étape 13 — Alimenter et vérifier le classeur Excel consolidé :**

Mettre à jour les onglets du classeur (L01_Data_Asset_Inventory_Gouvernance_UC_Auto_v2.xlsx), vérifier que chaque onglet affiche sa requête source, que les cellules critiques et anomalies sont mises en gras et en couleur, et que les saisies humaines restent isolées dans les tables ref_*   

**Étape 14 — Exécuter les actions correctives immédiates P0 (ACT-01 et ACT-02) :**

Révoquer SELECT sur prod_manufacturing.bronze_mes pour account users et retirer le workspace binding READ_ONLY de ws-auto-uat vers prod_manufacturing, puis mettre à jour le statut dans ref_plan_actions et ref_anomalies_registre   

**Étape 15 — Faire valider la cartographie par les Data Owners & archiver la livraison :**

Présenter les résultats aux Data Owners métiers, enregistrer leur décision (VALIDE ou VALIDE_AVEC_RESERVES) et la date dans ref_data_owners / 01_Synthèse_Validation, puis archiver le livrable final L01   


## Ordre d'exécution recommandé des scripts SQL

**`00_socle.sql` :** initialise le catalogue prod_governance, les schémas, les droits et les 4 tables de référentiel humain.

**`01_inventaire_patrimoine_c01.sql` :** extrait les bindings workspaces (LEFT JOIN ref_workspaces), schémas/volumes (LEFT JOIN ref_data_owners), tables/vues (LEFT JOIN resolved_owners vers ref_data_owners) et colonnes.

**`02_lineage_permissions_parite_c01.sql` :** calcule le lignage et les jobs (LEFT JOIN ref_data_owners), les privilèges effectifs et les écarts de parité DEV / UAT / PROD.

**`03_vues_export_c01.sql` :** crée les vues 

- [ ] `v_synthese_domaine_c01`,
- [ ] `v_anomalies_et_actions_c01` 
- [ ] `v_impact_tables_critiques` prêtes pour l'export ou la mise à jour du classeur Excel.



# Kit « Gouvernance Azure Databricks » – ETI automobile

Repo *governance-as-code* pour 1 metastore Unity Catalog (France Central) et 3 workspaces (dev / uat / prod).
Les données et jobs sont supposés déjà en production : le kit ne crée aucune donnée métier.

## Arborescence
| Dossier | Contenu |
|---|---|
| `docs/` | Taxonomie de tags, référentiel, plan d'action, runbooks, templates de livrables |
| `sql/` | Scripts numérotés 00 à 06 (un par module) + tests de recette |
| `tables/` | Contrats de table YAML (source de vérité des COMMENT / tags) |
| `policies/` | Fonctions et policies ABAC, avec rollback |
| `retention/` | Seed de la matrice de rétention (À VALIDER DPO) |
| `jobs/` | Jobs Python (snapshot DDL, contrats, purge, archivage audit, propagation PII) |
| `dashboards/` | Requêtes d'audit, de lineage et d'alertes |
| `ci/` | Pipeline Azure DevOps dev → uat → prod |
| `databricks.yml` | Databricks Asset Bundle (jobs planifiés) |

## Ordre d'exécution (en UAT d'abord)
**1. `sql/00_socle.sql`** (L'ensemble des scripts d'extraction et des tables intermédiaires/finales de la cartographie sont architecturés pour être persistés dans le schéma prod_governance.registry (via le socle 00_socle.sql)).

2. `jobs/apply_contracts.py` (commentaires + tags) puis `sql/01_table_definitions.sql`

3. `policies/01_functions.sql` puis `policies/02_policies.sql` puis `sql/tests/02_abac_recette.sql`

4. `sql/03_retention.sql` + `retention/retention_policy_seed.sql` (après validation DPO)

5. `sql/04_lineage.sql`, `sql/05_audit.sql`

6. `sql/06_delta_sharing.sql`

## Remplacements avant usage
`<ID_WS_PROD>`, `<ID_WS_UAT>`, `<URL_WS_*>`, `<SERVICE_CONNECTION>` sont à renseigner.
Les durées de rétention sont des **hypothèses À VALIDER** par le DPO et le juridique.

## Points à vérifier dans la doc Databricks (fonctionnalités évolutives)
- ABAC, tags gouvernés : syntaxe `CREATE POLICY` et prérequis de compute.
- `WITH RECURSIVE`, `current_recipient()` dans les vues partagées, lineage externe.
- Schémas `system.access.*` activés au niveau metastore.
