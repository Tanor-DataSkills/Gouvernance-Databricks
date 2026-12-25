
# ANO-07 — Contrôle de la dérive DEV / UAT / PROD dans Databricks

## 1. Présentation du contrôle

Dans le cadre de la gouvernance Databricks, le contrôle ANO-07 – Dérive DEV / UAT / PROD vise à vérifier que les différents environnements (Développement, Recette et Production) présentent une cohérence structurelle et fonctionnelle pour les objets critiques de la plateforme.

Objectif : vérifier que les environnements contiennent les mêmes structures et les mêmes définitions pour les objets critiques.

C'est le contrôle correspondant à ANO-07.

**Où regarder ?**

- Catalog Explorer de chaque workspace.

- DDL des tables.

- Historique des déploiements.

- Databricks Asset Bundles.

- Pipelines CI/CD.

- Dépendances des jobs.

Principe du contrôle : DEV, UAT et PROD doivent être alignés sur une même version de référence des objets critiques, tout en autorisant les différences de configuration propres à chaque environnement (catalogue, schéma, chemins de stockage, secrets, ressources, etc.).

De façon plus claire il ne doit y avoir une table créée directement dans PROD sans passer par DEV et UAT.

## 2. Techniques de contrôle à utiliser

Je recommande de combiner cinq techniques complémentaires pour obtenir des éléments de preuve fiables.
Il faut au préalable identifier les tables et colonnes critiques(concernées): 

### Technique 1 — Comparaison du contenu des Catalogs

À exécuter dans chacun des trois environnements :

>
     WITH env_tables AS (
    SELECT
        regexp_replace(
            table_catalog,
            '^(dev|uat|prod)_',
            ''
        ) AS domain_name,

        table_schema,
        table_name,

        MAX(CASE WHEN table_catalog LIKE 'dev_%'
            THEN table_type END) AS in_dev,

        MAX(CASE WHEN table_catalog LIKE 'uat_%'
            THEN table_type END) AS in_uat,

        MAX(CASE WHEN table_catalog LIKE 'prod_%'
            THEN table_type END) AS in_prod

    FROM system.information_schema.tables

    WHERE table_schema != 'information_schema'
      AND table_catalog NOT LIKE '%governance%'

    GROUP BY 1, 2, 3
   )

    SELECT
       domain_name,
       table_schema,
       table_name,
       in_dev,
       in_uat,
       in_prod,

    CASE
        WHEN in_dev IS NULL
            THEN 'ABSENT_DEV'

        WHEN in_uat IS NULL
            THEN 'ABSENT_UAT'

        WHEN in_prod IS NULL
            THEN 'ABSENT_PROD'

        WHEN in_dev != in_uat
          OR in_uat != in_prod
            THEN 'TYPE_DIFFERENT'

        ELSE 'CONFORME'
      END AS controle_parite

     FROM env_tables

     ORDER BY domain_name, table_schema, table_name;
>


### Résultat attendu:

<img width="992" height="433" alt="image" src="https://github.com/user-attachments/assets/76989f66-2543-498e-8dc0-41a208fdbb56" />

### Technique 2 — Comparaison des DDL
>
     WITH columns_env AS (
        SELECT
        regexp_replace(
            table_catalog,
            '^(dev|uat|prod)_',
            ''
        ) AS domain_name,

        table_schema,
        table_name,
        column_name,
        ordinal_position,

        MAX(CASE WHEN table_catalog LIKE 'dev_%'
            THEN data_type END) AS dev_type,

        MAX(CASE WHEN table_catalog LIKE 'uat_%'
            THEN data_type END) AS uat_type,

        MAX(CASE WHEN table_catalog LIKE 'prod_%'
            THEN data_type END) AS prod_type,

        MAX(CASE WHEN table_catalog LIKE 'dev_%'
            THEN is_nullable END) AS dev_nullable,

        MAX(CASE WHEN table_catalog LIKE 'uat_%'
            THEN is_nullable END) AS uat_nullable,

        MAX(CASE WHEN table_catalog LIKE 'prod_%'
            THEN is_nullable END) AS prod_nullable

    FROM system.information_schema.columns

    WHERE table_schema != 'information_schema'
      AND table_catalog NOT LIKE '%governance%'

    GROUP BY 1,2,3,4,5
    )

    SELECT *,
    CASE
        WHEN dev_type IS NULL THEN 'ABSENT_DEV'
        WHEN uat_type IS NULL THEN 'ABSENT_UAT'
        WHEN prod_type IS NULL THEN 'ABSENT_PROD'

        WHEN dev_type != uat_type
          OR uat_type != prod_type
            THEN 'TYPE_DIFFERENT'

        WHEN dev_nullable != uat_nullable
          OR uat_nullable != prod_nullable
            THEN 'NULLABILITY_DIFFERENT'

        ELSE 'CONFORME'
    END AS controle_parite_colonnes

    FROM columns_env

    ORDER BY domain_name, table_schema,
         table_name, ordinal_position;
>

### Resultat attendu:

<img width="891" height="436" alt="image" src="https://github.com/user-attachments/assets/a14a190e-72c4-49aa-9e56-941bfe6d89fb" />

> [!NOTE]
> Le contrôle de ANO-07 — Contrôle de la dérive DEV / UAT / PROD peut etre beaucoup large dans certains cas

## Éléments de preuve à collecter :

- Captures d'écran du Catalog Explorer dans les trois environnements.

- Liste des objets présents dans chaque environnement.

- Liste des objets manquants ou supplémentaires.

- Identification des différences de structure.


<img width="891" height="436" alt="image" src="https://github.com/user-attachments/assets/a14a190e-72c4-49aa-9e56-941bfe6d89fb" />


<img width="891" height="436" alt="image" src="https://github.com/user-attachments/assets/a14a190e-72c4-49aa-9e56-941bfe6d89fb" />

## Interprétation des anomalies et actions recommandées:

<img width="891" height="313" alt="image" src="https://github.com/user-attachments/assets/dbf5474d-3f32-4173-9446-28c2cd32706f" />


**Action ACT-05 : industrialiser les promotions DDL avec Databricks Asset Bundles (DABs).**

## Reporting(A prévoir pour l'automatisation futur)

<img width="935" height="586" alt="image" src="https://github.com/user-attachments/assets/6aee826f-73a2-45a4-8f92-b1f11d9fef4a" />


> [!IMPORTANT]
> 
> # Conclusion :

**A la phase de pré-audit nous avons recensé 2 tables critiques sont créées directement en PROD sans équivalent anonymisé en DEV/UAT (et dérive de colonne sur ctrl_dimensionnel_pieces).**
**- raw_supplier_contacts**
**- raw_operator_badges**

Ces informations de pré-audit doivent être renseigné manuellement dans l'onglet 09_Registre_Anomalies et présenté aux métiers pour validation.
Si l'anomalie ANO-07 — Contrôle de la dérive DEV / UAT / PROD confirmé.Il faut enregistrer l'information dans ref_anomalies_registre en renseignant simplement anomaly_id, detection_key, impacted_asset, action_owner et status — les champs par défaut (catégorie, sévérité, risque, action type, modèle SQL) remontent automatiquement depuis ref_catalogue_anomalies. Après exécution des requêtes on génère le fichier Excel.

**Risques réglementaires :** Impossible de valider les pipelines et règles ABAC avant mise en production.

**Actions de correction:** Versionner les DDL dans `prod_governance.registry`, convertir `dossiers_homologation_ue` en table Delta Managed et déployer la parité de schéma DEV/UAT/PROD via Databricks Asset Bundles (DABs).

**Commande SQL:** CONVERT TO DELTA parquet.`...` + Pipeline DABs



