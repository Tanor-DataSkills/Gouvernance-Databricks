Dans le cadre d'un projet de gouvernance Databricks, basez vous sur les informations ci-dessous pour produire le livrable excel en expliquant chaque détail et information des requetes et comment chaque sheet et cellule sont remplis.

Chantier C01 – Cartographie des données
Livrable
L01
 Data Asset Inventory – Registre des actifs de données
Objectif
Construire une vision exhaustive du patrimoine de données présent dans Unity Catalog.
Le consultant doit identifier :
- Les catalogues.
- Les schémas.
- Les tables et vues.
- Les colonnes.
- Les types de données.
- Les propriétaires.
- Les descriptions.
- Les volumes et dates de modification disponibles.
- Les tables critiques.
- Les dépendances entre les actifs.
- Les workspaces autorisés à accéder aux catalogues.

Checklist d'exécution
Checklist consultant
0/13
Lister les trois workspaces et vérifier leur rattachement au metastore
Inventorier les catalogues et leurs bindings workspace
Lister tous les schémas de chaque catalogue
Extraire les tables, vues et volumes
Extraire les colonnes et types de données
Identifier les propriétaires des actifs
Identifier les tables sans description
Identifier les tables sans propriétaire métier déclaré
Identifier les tables sensibles et critiques
Rapprocher les tables des jobs de production
Vérifier les permissions, groupes et les accès effectifs
Identifier les Jobs consommant les tables critiques.
Identifier les éventuelles incohérences DEV/UAT/PROD.
Produire le registre Excel consolidé
Faire valider la cartographie par les Data Owners


Requêtes SQL – Extraction du patrimoine
1. Inventaire des catalogues

sql
SHOW CATALOGS;
2. Inventaire des schémas

sql
SELECT
    catalog_name,
    schema_name,
    schema_owner,
    comment
FROM system.information_schema.schemata
WHERE catalog_name NOT IN ('system')
ORDER BY catalog_name, schema_name;
3. Inventaire des tables

sql
SELECT
    table_catalog,
    table_schema,
    table_name,
    table_type,
    table_owner,
    comment,
    created,
    last_altered
FROM system.information_schema.tables
WHERE table_catalog IN (
    'cat_manufacturing',
    'cat_quality',
    'cat_supply_chain',
    'cat_maintenance',
    'cat_vehicle',
    'cat_finance'
)
ORDER BY table_catalog, table_schema, table_name;
4. Inventaire des colonnes

sql
SELECT
    table_catalog,
    table_schema,
    table_name,
    column_name,
    ordinal_position,
    full_data_type,
    is_nullable,
    comment
FROM system.information_schema.columns
WHERE table_catalog IN (
    'cat_manufacturing',
    'cat_quality',
    'cat_supply_chain',
    'cat_maintenance',
    'cat_vehicle',
    'cat_finance'
)
ORDER BY
    table_catalog,
    table_schema,
    table_name,
    ordinal_position;
    
Ces requêtes utilisent les vues Information Schema. Il faut vérifier les droits de visibilité du compte d'exécution : l'inventaire retourné n'est pas nécessairement exhaustif pour un principal sans droits suffisants.

Exemple de livrable L01
Données entièrement fictives – extrait du registre de production.

Catalogue
Schéma
Table
Owner métier
Criticité
cat_manufacturing
silver
production_event
Manufacturing Manager
High
cat_manufacturing
gold
production_order
Production Director
Critical
cat_quality
silver
non_conformity
Quality Manager
High
cat_quality
gold
quality_kpi
Quality Director
High
cat_vehicle
gold
vehicle_traceability
Vehicle Data Owner
Critical
cat_finance
gold
production_cost
CFO
Critical
Indicateurs du livrable
286
Tables inventoriées
6
Domaines métiers
2 450
Colonnes inventoriées
3
Workspaces analysés
Ces valeurs sont des hypothèses de démonstration et non des résultats de scan.
Fichier à produire : L01_Data_Asset_Inventory.xlsx
Onglets :
1. Catalogues.
2. Schémas.
3. Tables.
4. Colonnes.
5. Owners.
6. Classification.
7. Permissions.
8. Workspaces.
9. Anomalies.
10. Synthèse KPI.
