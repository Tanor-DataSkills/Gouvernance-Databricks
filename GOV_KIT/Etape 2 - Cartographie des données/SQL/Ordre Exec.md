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
