# ANO-06 — ANO_MISSING_RLS

## 1. Objectif du contrôle

Dans le cadre de votre projet de gouvernance Databricks, l'objectif est de vérifier qu'il n'existe pas de défaut de cloisonnement des données OEE entre les différentes usines.

Le contrôle ANO-06 vise à confirmer qu'un utilisateur autorisé à consulter les indicateurs d'une usine ne peut pas accéder aux données des autres usines sans habilitation appropriée.

Il faut donc vérifier l'existence et l'efficacité des mécanismes de sécurité au niveau des lignes (Row-Level Security — RLS).

Point important : l'absence de filtre RLS ne signifie pas automatiquement qu'une vulnérabilité est exploitable. Il faut également vérifier si le cloisonnement est assuré par un autre mécanisme, par exemple des tables ou des vues distinctes avec des permissions spécifiques.

## 2- Démarche de vérification :

1- Identifier les tables et vues de production contenant les indicateurs OEE.

2- Identifier les colonnes permettant de distinguer les usines.

3- Consulter INFORMATION_SCHEMA.ROW_FILTERS pour rechercher les filtres de lignes associés aux tables.

4- Examiner les fonctions SQL de filtrage et les éventuelles politiques ABAC.

5- Vérifier les permissions accordées aux utilisateurs et aux groupes avec SHOW GRANTS.

6- Exécuter des requêtes SQL avec plusieurs comptes utilisateurs afin de vérifier les données réellement accessibles.

7- Vérifier qu'un accès direct aux tables sources ne permet pas de contourner le cloisonnement.


## 3. Consultation manuelle dans Databricks

### Technique 1 — Inspection des tables de production

Objectif : identifier les tables qui contiennent les indicateurs OEE et vérifier si elles disposent d'un attribut permettant de distinguer les usines.

Dans Databricks exécutez la requête ci-dessous pour identifier les fact_table présent dans le schéma oee:

>
     SHOW TABLES IN production.oee;
>

Puis, pour chaque table de fait identifiée :

>
     DESCRIBE TABLE EXTENDED production.oee.indicateurs_oee;
>

Rechercher notamment les colonnes suivantes :

- plant_id

- plant_code

- factory_id

- site_id

- usine

<img width="1031" height="435" alt="image" src="https://github.com/user-attachments/assets/bb83189a-7a8b-4e81-9566-e5ad94b5cbe4" />


La présence d'une colonne plant_id ne constitue pas une protection. Elle permet simplement de disposer d'un critère de filtrage.

### Technique 2 — Vérification de l'existence des Row Filters

C'est le contrôle SQL le plus important pour ANO-06.

Avec Unity Catalog, Databricks expose une vue système permettant de consulter les filtres de lignes configurés sur les tables : INFORMATION_SCHEMA.ROW_FILTERS.

>
    SELECT
        CATALOG_NAME,
        SCHEMA_NAME,
        TABLE_NAME,
        FILTER_CATALOG,
        FILTER_SCHEMA,
        FILTER_NAME,
        FILTER_COL_USAGE
    FROM production.INFORMATION_SCHEMA.ROW_FILTERS
    ORDER BY SCHEMA_NAME, TABLE_NAME;
>

Interprétation des résultats :

<img width="884" height="208" alt="image" src="https://github.com/user-attachments/assets/15b2cb55-f429-4c81-9f32-e65187a59ecb" />

Il faut notamment vérifier que les tables contenant les données OEE disposent bien d'un filtre associé à une fonction de sécurité.

Il faut notamment vérifier que les tables contenant les données OEE disposent bien d'un filtre associé à une fonction de sécurité.

Attention : cette vue ne présente que les relations sur lesquelles l'utilisateur exécutant la requête possède les permissions nécessaires. Une absence de résultat ne prouve donc pas, à elle seule, l'absence globale de RLS.

### Technique 3 — Vérification manuelle dans Catalog Explorer

Il faut effectuer cette vérification avec un compte disposant d'une visibilité suffisante sur le catalogue.

Cette vérification permet de compléter les résultats SQL.

Dans Databricks :

1- Ouvrir Catalog.

2- Sélectionner le catalogue de production.

3- Ouvrir le schéma contenant les tables OEE.

4- Sélectionner une table.

5- Accéder à l'onglet Overview.

6- Rechercher la section Row filter.

7- Vérifier si une fonction de filtrage est associée à la table.

Pour chaque table, relever :

- La présence ou l'absence d'un Row Filter.

- Le nom de la fonction SQL associée.

- Les colonnes utilisées par cette fonction.

- Les conditions d'accès définies dans la fonction.

<img width="926" height="472" alt="image" src="https://github.com/user-attachments/assets/bfec6742-c057-4d47-ac9a-abcd1aa9cd33" />


Si aucun filtre n'est configuré, noter explicitement cette absence.

### Point complémentaire : 

Vérifier également les éventuelles politiques ABAC (Attribute-Based Access Control) associées au catalogue ou au schéma. Ces politiques peuvent appliquer des restrictions de lignes sans qu'un Row Filter soit directement attaché à chaque table. Databricks recommande cette approche pour centraliser les règles de filtrage sur plusieurs tables. 


## Condition de déclaration de l'anomalie :

L'anomalie ANO_MISSING_RLS est confirmée lorsqu'aucun mécanisme de cloisonnement efficace n'est identifié et que les tests démontrent qu'un utilisateur peut consulter des données d'usines pour lesquelles il ne dispose pas d'habilitation.

## Éléments de preuve à conserver :

- Captures de Catalog Explorer.
- Résultats des requêtes SQL sur les Row Filters.
- Définitions des fonctions de sécurité.
- Résultats des contrôles de permissions.
- Résultats des tests d'accès inter-usines.
- Identification des tables et utilisateurs concernés.
