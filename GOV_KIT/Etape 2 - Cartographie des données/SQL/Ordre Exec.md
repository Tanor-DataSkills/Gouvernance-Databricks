Voici la checklist opérationnelle pas à pas pour exécuter, consolider, fiabiliser et livrer L01 – Data Asset Inventory (Chantier C01) dans l'ordre logique jusqu'à la validation officielle par les Data Owners.

## Phase 1 : Prérequis & Socle Unity Catalog (prod_governance)

- [ ] **Étape 1 — Activer les System Schemas au niveau du Metastore :**

Faire activer par l'Administrateur de Compte les schémas access, lakeflow, query et compute sur uc-metastore-france-central (France Central).

- [ ] **Étape 2 — Déployer le catalogue et les schémas de gouvernance (**00_socle.sql**) :**

Créer prod_governance ainsi que les 5 schémas (registry, abac, audit, lineage, sharing) et appliquer les droits de base (GRP_DBX_STEWARDS_PROD, GRP_DBX_AUDITORS, account users, GRP_DBX_SP_PIPELINES).

- [ ] **Étape 3 —** Créer les tables persistantes du registre C01 : Exécuter la création des 5 tables Delta :

  Dans prod_governance.registry 
 
     - [ ]  `L01_asset_inventory`,
     - [ ]  `L01_columns_catalog`,
     - [ ]  `L01_lineage_jobs`,
     - [ ]  `L01_anomalies_registre`,
     - [ ]  `L01_plan_actions`
           
  Dans prod_governance.lineage
 
     - [ ]  la vue `v_impact_tables_critiques`

## Phase 2 : Extraction Technique & Topologique du Patrimoine

- [ ] **Étape 4 — Vérifier les 3 Workspaces et le rattachement au Metastore :**

Contrôler ws-auto-dev (1001001), ws-auto-uat (1002002) et ws-auto-prod (1003003) rattachés à uc-metastore-france-central (**`02_Workspaces_&_Catalogs`**).

- [ ] **Étape 5 — Inventorier les catalogues et leurs Workspace Bindings :**

Extraire via `system.information_schema.catalogs` et `catalog_workspace_bindings` les catalogues (prod_manufacturing, prod_supply_chain, prod_rd_qualite, prod_governance et leurs équivalents dev_* / uat_* ou catalog_name <> '__databricks_internal'), le type de binding (READ_WRITE / READ_ONLY) et le mode d'isolation (**`02_Workspaces_&_Catalogs`**).

- [ ] **Étape 6 — Lister tous les schémas et Volumes UC :**

Extraire via `system.information_schema.schemata` et `volumes` les 14 schémas (couches Médaillon Bronze/Silver/Gold et schémas de gouvernance) ainsi que les volumes externes ADLS Gen2 (**`03_Schemas_&_Volumes`**).

- [ ] **Étape 7 — Extraire les tables, vues, volumes et dates de modification :**

 Alimenter `L01_asset_inventory (04_Tables_&_Vues)` via `system.information_schema.tables`, puis enrichir avec DESCRIBE DETAIL et le Delta Log pour obtenir la volumétrie en Go, le nombre de lignes estimées, le format (DELTA / PARQUET) et last_altered.

- [ ] **Étape 8 — Extraire les colonnes et types de données :**

 Alimenter `L01_columns_catalog (05_Colonnes_&_Sensibilité)` via `system.information_schema.columns` avec position ordinale, full_data_type, nullabilité et commentaire.

## Phase 3 : Qualification Métier, Réglementaire, Lignage & Sécurité

- [ ] **Étape 9 — Identifier les propriétaires techniques et métiers :**

 Croiser table_owner (groupes Entra ID vs comptes nominatifs user.* ou Service Principals sp-*) avec les Data Owners métiers déclarés (L. Moreau, C. Lefèvre, H. Delacroix, CDO) (** **`04_Tables_&_Vues`**).

- [ ] **Étape 10 — Repérer les tables et colonnes sans description ou sans owner métier :**

 Filtrer les actifs à comment vide ou business_owner = 'NON DÉCLARÉ', en ciblant prioritairement les tables à fort impact (**`04_Tables_&_Vues, 05_Colonnes_&_Sensibilité`**).

- [ ] **Étape 11 — Qualifier les tables et colonnes sensibles / critiques :**

 Marquer les actifs critiques selon les contraintes RGPD (matricules, identités opérateurs, emails/téléphones/IBAN fournisseurs, VIN, GPS) et IATF 16949 / traçabilité sécurité 15 ans, et renseigner le tag ABAC cible pour le chantier C03 (**`04_Tables_&_Vues, 05_Colonnes_&_Sensibilité`**).

- [ ] **Étape 12 — Rapprocher les tables des jobs de production et isoler ceux consommant les tables critiques :**

 Croiser `system.access.table_lineage` et `system.lakeflow.jobs` sur 30 jours dans `L01_lineage_jobs (06_Lineage_&_Jobs_Prod)` et projeter via `v_impact_tables_critiques` les pipelines DLT, Workflows et notebooks ad-hoc (run_as_user_name, volume de runs, export hors UC).

- [ ] **Étape 13 — Auditer les permissions effectives et la parité DEV / UAT / PROD :**

 Extraire les privilèges via `system.information_schema.*_privileges` (**`07_Permissions_&_Accès`**) et exécuter la requête comparative inter-environnements (08_Parité_DEV_UAT_PROD) pour détecter les absences de tables, dérives de colonnes ou créations directes en PROD.

## Phase 4 : Consolidation, Plan d'Actions & Livraison Officielle

- [ ] **Étape 14 — Consolider le Registre des Anomalies (09_Registre_Anomalies) :**

 Documenter chaque écart (ANO-01 à ANO-08) avec sa sévérité (CRITIQUE, HAUTE, MOYENNE), l'actif impacté, le risque réglementaire (RGPD / IATF 16949) et le responsable.

- [ ] **Étape 15 — Formaliser le Plan de Recommandations (10_Plan_Recommandations) :**

 Rédiger les actions correctives (ACT-01 à ACT-08) par priorité (P0 sous 48h à P3), avec la commande SQL ou le livrable technique, l'échéance cible et le chantier aval (C01 à C06).

- [ ] **Étape 16 — Générer et vérifier le classeur Excel consolidé (L01_Data_Asset_Inventory_Gouvernance_UC_Auto.xlsx) :**

 Vérifier que chacun des 10 onglets affiche sa requête source en en-tête, que les cellules clés et anomalies sont mises en gras et en couleur, et que la synthèse (01_Synthèse_Validation) est prête pour signature.

- [ ] **Étape 17 — Lancer les remédiations P0 immédiates :**

 Exécuter en priorité ACT-01 (révocation de SELECT à account users sur prod_manufacturing.bronze_mes) et ACT-02 (suppression du binding READ_ONLY de ws-auto-uat vers prod_manufacturing).

- [ ] **Étape 18 — Faire valider la cartographie par les Data Owners & archiver la livraison :**

 Tenir le comité de validation avec les Data Owners (M. Laurent Moreau, Mme Claire Lefèvre, M. Henri Delacroix), renseigner le statut (VALIDÉ ou VALIDÉ AVEC RÉSERVES) et la date dans 01_Synthèse_Validation, puis archiver le classeur final et le snapshot dans prod_governance.registry.


## Ce qui nécessite une saisie manuelle ou une validation humaine

Même après l'exécution isolée ou automatisée de ces requêtes, certaines colonnes ou onglets ne peuvent pas être remplis de façon fiable par une simple requête SQL :

- Le champ `Data owner` se trouvant dans les onglets **`01_Synthèse_Validation`** et `04_Tables_&_Vues` disposent des valeurs ne se trouvant pas dans Unity catalog qu'il faut saisir et mettre à jour dans Excel manuellement.

- La qualification fine de la criticité et de la sensibilité dans les onglets(`04_Tables_&_Vues`, `05_Colonnes_&_Sensibilité`) : une règle automatique détecte des motifs évidents (vin, iban, email), mais un steward ou un juriste/RSSI doit confirmer le périmètre exact RGPD et IATF 16949 / traçabilité 15 ans (et éviter les faux positifs ou omissions sur des colonnes mal nommées).Il faut donc une collaboration en amont avec un steward ou un juriste/RSSI pour cadrer le périmètre exact RGPD et IATF 16949(règle de classification des données)

- Certains champs d'analyse de l'onglet **`09_Registre_Anomalies`** telsque la rédaction de l'écart (ANO-01 à ANO-08)), de la sévérité et du risque réglementaire est une analyse de gouvernance (éventuellement assistée par un script qui remonte les candidats d'anomalies, mais finalisée manuellement).

- Plan de recommandations (**`10_Plan_Recommandations`**) : le choix des priorités (P0 à P3), des commandes sql cibles et des échéances dépend du contexte opérationnel de l'ETI et des arbitrages avec les équipes IT/Métier.

Dans Excel, vous pouvez alimenter les onglets 02 à 08 par export/requête et maintenir les onglets **`01_Synthèse_Validation`**, **`09_Registre_Anomalies`** et **`10_Plan_Recommandations`** (ou les synchroniser via un petit script Python/SQL vers ces tables de référence).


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
