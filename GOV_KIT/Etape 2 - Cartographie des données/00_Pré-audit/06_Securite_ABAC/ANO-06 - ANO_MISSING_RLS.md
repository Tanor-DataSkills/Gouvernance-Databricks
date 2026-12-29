# ANO-06 — ANO_MISSING_RLS

## 1. Objectif du contrôle

Dans le cadre de votre projet de gouvernance Databricks, l'objectif est de vérifier qu'il n'existe pas de défaut de cloisonnement des données OEE entre les différentes usines.

Le contrôle ANO-06 vise à confirmer qu'un utilisateur autorisé à consulter les indicateurs d'une usine ne peut pas accéder aux données des autres usines sans habilitation appropriée.

Il faut donc vérifier l'existence et l'efficacité des mécanismes de sécurité au niveau des lignes (Row-Level Security — RLS).

Point important : l'absence de filtre RLS ne signifie pas automatiquement qu'une vulnérabilité est exploitable. Il faut également vérifier si le cloisonnement est assuré par un autre mécanisme, par exemple des tables ou des vues distinctes avec des permissions spécifiques.

Principe de gouvernance:

- Cloisonnement logique des données.

- Contrôle d'accès au niveau des lignes.

- Moindre privilège.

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

**Objectif :**

Recenser les tables qui contiennent les indicateurs OEE(Fact tables) et vérifier si elles disposent d'un attribut permettant de distinguer les usines.

On peut se renseigner directement auprès des équipes ou executer directement dans Databricks la requête ci-dessous pour identifier les fact_table présent dans le schéma oee:

>
    --Requête à appliquer sur le schéma qui alimente les dashboards
     SHOW TABLES IN production.oee;
>

Puis, pour chaque table de fait identifiée :

>
    --Pour chaque Fact table recensé on identifie la colonne clé usine
    DESCRIBE TABLE EXTENDED production.oee.indicateurs_oee;
>

Rechercher notamment les colonnes suivantes :

>
   plant_id, plant_code, factory_id, site_id, usine
>

<img width="1710" height="280" alt="image" src="https://github.com/user-attachments/assets/9b318875-913a-4690-94a6-f2c5d3972139" />

> [!NOTE]
> 
> La présence d'une colonne plant_id ou site_id ou usine ne constitue pas une protection. Elle permet simplement de disposer d'un critère de filtrage.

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

### Résultat attendu:

<img width="1474" height="404" alt="image" src="https://github.com/user-attachments/assets/cf9f5dbd-b61b-456c-afd6-05ff65417774" />

### Interprétation des résultats :

- Si une Fact_table apparait dans la sortie alors un ROW FILTER est associé cette table.

- Si une Fact_table n'apparait pas dans la sortie cela signifie qu'aucun ROW FILTER visible n'est associé à cette table dans ce périmètre

- Certaines Fact_tables apparaissent d'autres non alors la couverture RLS est potentiellement incomplète

> [!NOTE]
> Le périmètre doit couvrir les Fact_table recensées au départ
> 
> Attention : cette vue ne présente que les relations sur lesquelles l'utilisateur exécutant la requête possède les permissions nécessaires. Une absence de résultat ne prouve donc pas, à elle seule, l'absence globale de RLS.

### Technique 3 — Vérification manuelle dans Catalog Explorer

Il faut effectuer cette vérification avec un compte disposant d'une visibilité suffisante sur le catalogue.

Cette vérification permet de compléter les résultats SQL.

### Dans Databricks :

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

> [!NOTE]
> ### Point complémentaire : 
> Vérifier également les éventuelles politiques ABAC (Attribute-Based Access Control) associées au catalogue ou au schéma. Ces politiques peuvent appliquer des restrictions de lignes sans qu'un Row Filter soit directement attaché à chaque table. Databricks recommande cette approche pour centraliser les règles de filtrage sur plusieurs tables. 

<img width="913" height="537" alt="image" src="https://github.com/user-attachments/assets/495a597a-9d82-449b-96c8-82e8f8b35d75" />

### Technique 4 — Vérification des fonctions de sécurité SQL

Un Row Filter Databricks repose notamment sur une fonction SQL (UDF) qui détermine quelles lignes peuvent être consultées.

Pour identifier les fonctions associées, utiliser les résultats de INFORMATION_SCHEMA.ROW_FILTERS.

Puis examiner la définition de chaque fonction : à répéter pour chaque fonction row_filter identifiée dans Technique 2
 
>
     DESCRIBE FUNCTION EXTENDED
     production.security.filter_by_plant;
>

### Resultat attendu:

### constat_rls_tables_usine

<img width="855" height="693" alt="image" src="https://github.com/user-attachments/assets/ff286d61-fd7b-4d86-84d0-52bb1fd1b2b4" />


Vérifier que la logique prend en compte :

- L'identité de l'utilisateur connecté.

- Les groupes auxquels il appartient.

- Les usines autorisées.

- La colonne identifiant l'usine dans la table.

Par exemple, une fonction de filtrage doit conceptuellement appliquer la règle suivante :

Utilisateur A → Usine 01

Utilisateur B → Usine 02

Utilisateur C → Usines 01 et 02

L'objectif est de s'assurer que le filtrage repose sur les habilitations réelles et non sur une simple condition statique.

## 4. Contrôle des permissions et des habilitations (droit de select pour chaque groupe sur une Fact_table)

L'absence de Row Filter ne suffit pas pour conclure à une absence totale de cloisonnement. En effet même si le rls est créé et attaché à une table mais que les groupes n'ont pas les grants(autorisation différentes de SELECT) qu'il faut alors le cloisonnement sera absent.

Il faut examiner les droits accordés aux utilisateurs et aux groupes avec SHOW GRANTS.

Exécuter :

>
     --Requête à exécuter pour voir les privilège sur chaque Fact_table
     SHOW GRANTS ON TABLE
     production.oee.indicateurs_oee;
>

### Résultat attendu

Pour chaque Fact table il faut recenser les privilèges accordés pour chaque groupe d'utilisateurs:

### Privilege_rls_fact_table_name

<img width="1416" height="398" alt="image" src="https://github.com/user-attachments/assets/ec525128-a0d2-466c-9e31-9d0100283514" />

### Interprétation:

Identifier les groupes qui possèdent le droit SELECT(Les groupes doivent avoir un droit de SELECT sur chaque table ou view  de fait).

Il faut également vérifier si les utilisateurs accèdent aux données par des vues SQL spécifiques.

En effet, une vue peut intégrer une restriction de données sans Row Filter sur la table source.

### Conclusion intermédiaire : 

l'analyse doit couvrir les tables, les vues, les Row Filters, les politiques ABAC et les permissions Unity Catalog.

## 5. Test SQL pour confirmer l'efficacité du cloisonnement

Cette étape est indispensable : il ne suffit pas de constater la présence d'un filtre dans les métadonnées. Il faut vérifier son comportement réel.

En quelque sorte il faut vérifier si les RLS constatés produisent effectivement les résultats escomptés; il faut exécuter des requêtes SQL avec plusieurs comptes utilisateurs afin de vérifier les données réellement accessibles.
Il faut appliquer 3 types de tests:

### Test A — Identifier les données accessibles par utilisateur

Exécuter la requête avec un compte utilisateur de l'usine 01 :

>
    SELECT
        plant_id,
        COUNT(*) AS nb_enregistrements
    FROM production.oee.indicateurs_oee
    GROUP BY plant_id
    ORDER BY plant_id;
>

Résultat attendu si le cloisonnement fonctionne :

<img width="860" height="173" alt="image" src="https://github.com/user-attachments/assets/bb148e1a-b290-4542-bdc1-0829256867de" />

Résultat potentiellement révélateur d'une anomalie :

<img width="866" height="262" alt="image" src="https://github.com/user-attachments/assets/79442a4b-0535-4acb-aed9-ec6cb17b7c65" />

Le test doit être exécuté avec un véritable compte utilisateur représentatif, et non uniquement avec un compte administrateur.

### Test B — Comparer les résultats entre deux utilisateurs

Réaliser le même test avec :

- Un utilisateur autorisé uniquement sur l'usine 01.

- Un utilisateur autorisé uniquement sur l'usine 02.

- Un administrateur autorisé sur toutes les usines.

Vérifier que chaque utilisateur dispose exclusivement de son périmètre autorisé.

> [!NOTE]
> Attention : deux utilisateurs différents doivent ouvrir leurs propres sessions Databricks. Modifier simplement une variable SQL ne permet pas de simuler leur identité réelle.

## Test C — Vérifier l'accès direct à la table source

Il faut également vérifier que les utilisateurs ne peuvent pas contourner les restrictions en interrogeant directement la table physique.

Exemple :

>
    SELECT *
    FROM production.oee.indicateurs_oee
    WHERE plant_id = 'USINE_02';
>

**Ce test doit être réalisé avec le compte de l'utilisateur autorisé uniquement sur l'usine 01.**

> [!NOTE]
> **Résultat attendu :** aucune donnée de l'usine 02 ne doit être retournée.

Si les données sont retournées, il existe un risque de cloisonnement insuffisant.

<img width="900" height="492" alt="image" src="https://github.com/user-attachments/assets/d32d7c12-0fa8-4b7d-a3a1-fb8ee1fe5a6e" />


<img width="919" height="706" alt="image" src="https://github.com/user-attachments/assets/bdeacfef-db23-476f-8026-4b8a23ca347d" />



## Condition de déclaration de l'anomalie :

L'anomalie ANO_MISSING_RLS est confirmée lorsqu'aucun mécanisme de cloisonnement efficace n'est identifié et que les tests démontrent qu'un utilisateur peut consulter des données d'usines pour lesquelles il ne dispose pas d'habilitation.

## Éléments de preuve à conserver :

- Captures de Catalog Explorer.
- Résultats des requêtes SQL sur les Row Filters.
- Définitions des fonctions de sécurité.
- Résultats des contrôles de permissions.
- Résultats des tests d'accès inter-usines.
- Identification des tables et utilisateurs concernés.


L'anomalie est Absence confirmée de cloisonnement est confirmé si:

- Aucun Row Filter.

- Aucune politique ABAC restrictive.

- Aucune vue sécurisée ou séparation alternative.

- Un utilisateur peut consulter les données des autres usines.

> [!IMPORTANT]
> 
> # Conclusion :

**A la phase de pré-audit nous avons recensé une Fact table (prod_manufacturing.gold_oee.fact_oee_journalier) dont les groupes usines (GRP_DBX_USINE_BRON, DOUAI) ont SELECT sur la table globale sans filtre de ligne (RLS) : chaque usine voit les KPI des autres sites.**

Ces informations de pré-audit doivent être renseigné manuellement dans l'onglet 09_Registre_Anomalies et présenté aux métiers pour validation.
Si l'anomalie ANO_MISSING_RLS est confirmé.Il faut enregistrer l'information dans ref_anomalies_registre en renseignant simplement anomaly_id, detection_key, impacted_asset, action_owner et status — les champs par défaut (catégorie, sévérité, risque, action type, modèle SQL) remontent automatiquement depuis ref_catalogue_anomalies. Après exécution des requêtes on génère le fichier Excel.

**Risques réglementaires :** Cloisonnement inter-sites non respecté.

**Actions de correction:** Appliquer les tags UC (`pii_type`, `site_usine`, `criticality`) et déployer les fonctions de masquage (matricules, emails, IBAN, VIN) et filtres de lignes (Bron/Douai/Valenciennes) dans `prod_governance.abac`.

**Commande SQL:** ALTER TABLE ... SET TAGS / SET MASK / SET ROW FILTER


On peut élargir le pré_audit sur le masking column et ABAC Policies

> [!NOTE]
> **Column Masks**

La requête ci-dessous permet de lister l'ensemble des MASK column appliquées sur les tables

>
     SELECT
         table_catalog,
         table_schema,
         table_name,
         column_name,
         mask_name,
         using_columns
     FROM system.information_schema.column_masks
     ORDER BY table_catalog, table_schema, table_name, column_name;
>


Si aucun masque n’est encore déployé dans votre environnement, la requête renvoie 0 ligne.

La liste des colonnes à masquer se présente sous la forme suivante:

<img width="1470" height="278" alt="image" src="https://github.com/user-attachments/assets/9e55323b-6135-419d-ae2b-2c243cb647ed" />

> [!NOTE]
> **ABAC Policies**

Vérifier également les éventuelles politiques ABAC (Attribute-Based Access Control) associées au catalogue ou au schéma. Ces politiques peuvent appliquer des restrictions de lignes sans qu'un Row Filter soit directement attaché à chaque table. Databricks recommande cette approche pour centraliser les règles de filtrage sur plusieurs tables. 

### Référentiel de tags des tables et colonnes

Le référentiel de tags doit etre élaboré lors de la phase de pré-audit

<img width="1855" height="364" alt="image" src="https://github.com/user-attachments/assets/f313a20c-3b8e-4dc8-b996-b213cfc87c54" />
---

<img width="913" height="537" alt="image" src="https://github.com/user-attachments/assets/495a597a-9d82-449b-96c8-82e8f8b35d75" />
