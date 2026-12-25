
# ANO-05 — Tables PII sans description ni Data Owner

Dans le cadre du projet de gouvernance Databricks, le contrôle ANO-05 vise à identifier les tables qui présentent simultanément les caractéristiques suivantes :

- Elles contiennent des données à caractère personnel (PII – Personally Identifiable Information).

- Elles ne disposent pas d'une description SQL permettant de documenter leur contenu et leur finalité.

- Elles ne disposent pas d'un Data Owner clairement identifié.

L'objectif est de détecter les défauts de gouvernance afin de garantir :

- La connaissance du patrimoine de données.

- L'identification des responsabilités métier.

- La traçabilité des finalités de traitement.

- La documentation des données sensibles.

- Le respect des exigences de classification et de protection des données personnelles.

**1- Principe de gouvernance :** aucune table contenant des données PII ne devrait être dépourvue de documentation et de responsabilité métier clairement définie.

**A- Anomalie recherchée :** Les tables contenant des PII(données personelles affichées, ne disposant pas de description pour documenter leur contenu et leur finalité; qui ne disposent pas d'un Data Owner clairement identifié.

**Actifs concernés :**

raw_operator_badges

raw_supplier_contacts

raw_telemetry_vehicules_test

**2- Techniques de diagnostique**

Il faut combiner quatre techniques complémentaires dans Databricks :

- Consultation manuelle des métadonnées.

- Analyse SQL du catalogue Unity Catalog.

- Détection des données PII à travers les classifications et les tags.

- Croisement des résultats pour identifier les tables non conformes.

**A- Technique 1: Consultation manuelle des metadata:**

HAUTE · P1
<img width="2368" height="1352" alt="image" src="https://github.com/user-attachments/assets/e8f3f667-4a8c-4bac-aa5f-36751e9721ac" />

**Étapes à suivre :**

1- Accéder au Workspace Databricks

2- Ouvrir le menu Catalog (Unity Catalog)

3- Sélectionner le catalogue concerné

4- Parcourir les schémas et les tables

5- Sélectionner une table susceptible de contenir des données personnelles

6- Consulter les informations disponibles dans ses propriétés


<img width="876" height="369" alt="image" src="https://github.com/user-attachments/assets/a0b34728-fd8a-4d26-8c18-ea3e23f56a78" />


**Limite :** cette approche est pertinente pour une première investigation, mais devient difficile à maintenir lorsque le patrimoine comporte plusieurs centaines ou milliers de tables.

**B- Technique 2 – Requêtes SQL sur Unity Catalog**

Cette technique permet d'automatiser la recherche des tables sans description SQL et sans Data Owner.

Unity Catalog expose les métadonnées à travers différentes vues système.

**B1- Identifier les tables sans description**

La vue system.information_schema.tables permet de consulter les métadonnées des tables.

>
     --Cette requête identifie les tables physiques sans description.
    SELECT
       table_catalog,
       table_schema,
       table_name,
       table_owner,
       comment
     FROM system.information_schema.tables
     WHERE table_catalog IN (
       'prod_manufacturing',
       'prod_supply_chain',
       'prod_rd_qualite'
    )
       AND (
        comment IS NULL
        OR TRIM(comment) = ''
    )
    ORDER BY table_catalog, table_schema, table_name;
>

### Résultat attendu:

**Tables sans description(commentaire)**

<img width="1046" height="274" alt="image" src="https://github.com/user-attachments/assets/06db0b90-0bb8-4931-b768-5d7028538149" />

**B2- Identifier les tables sans Data Owner**

La vue system.information_schema.table_tags permet de rechercher les tags associés aux tables, si le Data Owner est géré sous forme de tag.

Exemple de convention :

- data_owner = finance

- data_owner = marketing

- data_owner = rh

>
     --Cette requête détecte les tables sans tag data_owner
       SELECT
         t.table_catalog,
         t.table_schema,
         t.table_name
     FROM system.information_schema.tables t
     LEFT JOIN system.information_schema.table_tags tg
         ON t.table_catalog = tg.catalog_name
         AND t.table_schema = tg.schema_name
         AND t.table_name = tg.table_name
         AND LOWER(tg.tag_name) = 'data_owner'
     WHERE t.table_type = 'BASE TABLE'
       AND tg.table_name IS NULL;
>

Attention : si le Data Owner est géré via le propriétaire technique de l'objet Databricks (OWNER), il faut contrôler séparément cette information. Un propriétaire technique n'est pas nécessairement le Data Owner métier.

**B3- Identifier les tables contenant des données PII**

Deux approches sont possibles:

**Approche 1 : exploitation des tags de classification**

Si votre organisation utilise des tags Unity Catalog pour classifier les données, vous pouvez exploiter les tags associés aux colonnes.

Exemples de tags :

<img width="887" height="240" alt="image" src="https://github.com/user-attachments/assets/13e77216-bb9e-40d5-a221-c8416b0e10f4" />

>
    --Cette requête constitue un exemple à adapter à votre convention de tagging 
     SELECT DISTINCT
         catalog_name,
         schema_name,
         table_name
     FROM system.information_schema.column_tags
     WHERE LOWER(tag_name) IN ('pii', 'classification')
       AND LOWER(tag_value) IN ('true', 'pii');
>

**Approche 2 : exploitation des noms de colonnes**

En l'absence de tags PII, une première détection peut être réalisée à partir des noms de colonnes.

Exemples de mots-clés :

- email

- mail

- phone

- telephone

- mobile

- firstname

- lastname

- birthdate

- address

- social_security_number

- customer_id

Exemple SQL :

>
     SELECT DISTINCT
         table_catalog,
         table_schema,
         table_name
     FROM system.information_schema.columns
     WHERE LOWER(column_name) RLIKE
         'email|mail|phone|telephone|mobile|firstname|lastname|birthdate|address';
>
Cette méthode permet de détecter des candidats PII, mais elle ne constitue pas une preuve de présence de données personnelles.

Par exemple, une colonne customer_id peut contenir un identifiant technique ou un identifiant directement rattachable à une personne.

**C- Technique 3 – Utiliser les fonctionnalités de classification automatique Databricks**

Point important : la détection automatique doit être complétée par une validation métier et, lorsque nécessaire, une analyse du contenu réel des colonnes. Les noms de colonnes seuls ne permettent pas de conclure.

**D- Technique 4 – Croisement des résultats pour identifier les tables ANO-05**

C'est l'étape centrale du contrôle.

Il faut croiser trois informations :

- La présence de données PII.

- L'absence de description SQL.

- L'absence de Data Owner.

Le résultat doit contenir uniquement les tables qui répondent aux trois critères.

L'exemple suivant suppose que :

- Les tags PII sont portés par les colonnes.

- Le Data Owner est identifié par un tag de table data_owner.

- La description de la table est stockée dans comment.

### Croisement des résultats 
>
       WITH pii_tables AS (
        SELECT DISTINCT
            catalog_name,
            schema_name,
            table_name
         FROM system.information_schema.column_tags
        WHERE LOWER(tag_name) = 'pii'
          AND LOWER(tag_value) IN ('true', 'yes', 'oui', '1')
    ),
    owner_metadata AS (
        SELECT
            catalog_name,
            schema_name,
            table_name,
            MAX(TRIM(tag_value)) AS data_owner
        FROM system.information_schema.table_tags
        WHERE LOWER(tag_name) = 'data_owner'
          AND TRIM(tag_value) <> ''
        GROUP BY catalog_name, schema_name, table_name
    ),
    tables_enriched AS (
       SELECT
            t.table_catalog AS `Catalog`,
            t.table_schema AS `Schema`,
            t.table_name AS `Table`,
            CASE
                WHEN p.table_name IS NOT NULL THEN 'Oui'
                ELSE 'Non'
            END AS PII,
            CASE
                WHEN t.comment IS NULL OR TRIM(t.comment) = '' THEN 'Absente'
                ELSE 'Présente'
            END AS Description,
            COALESCE(o.data_owner, 'Absent') AS Owner
         FROM system.information_schema.tables t
        LEFT JOIN pii_tables p
            ON t.table_catalog = p.catalog_name
           AND t.table_schema  = p.schema_name
           AND t.table_name    = p.table_name
        LEFT JOIN owner_metadata o
            ON t.table_catalog = o.catalog_name
           AND t.table_schema  = o.schema_name
           AND t.table_name    = o.table_name
        WHERE t.table_type IN ('BASE TABLE', 'MANAGED', 'EXTERNAL')
          -- Optionnel : restreindre au périmètre du projet
          -- AND t.table_catalog IN ('prod_manufacturing', 'prod_supply_chain', 'prod_rd_qualite')
    )
    SELECT
        `Catalog`,
        `Schema`,
        `Table`,
        PII,
        Description,
        Owner,
        CASE
            WHEN PII = 'Non' THEN 'Hors périmètre'
            WHEN Owner = 'Absent' THEN 'Non conforme'
            WHEN Description = 'Absente' THEN 'À contrôler'
            ELSE 'Conforme'
        END AS `Résultat`
    FROM tables_enriched
    ORDER BY `Catalog`, `Schema`, `Table`;
>

### Résultat attendu :

<img width="1263" height="501" alt="image" src="https://github.com/user-attachments/assets/9fe17efb-4010-4fff-88f4-a7dfb9d3006e" />

Identifier manuellement les tables pour lesquelles :

- La description est absente ou vide

- Le propriétaire métier(Owner) n'est pas renseigné

- Des colonnes contiennent des informations personnelles

<img width="964" height="292" alt="image" src="https://github.com/user-attachments/assets/33ba0517-a518-4cc8-b263-506ac648dffd" />

La troisième ligne est à traiter selon le périmètre exact du contrôle : elle ne répond pas au critère « sans Data Owner », mais présente tout de même un défaut documentaire.

**4 – Construire une matrice de qualification**

<img width="900" height="194" alt="image" src="https://github.com/user-attachments/assets/9866451d-dff0-4b85-9c32-f2c211fd55c7" />


Critère de qualification

L'anomalie est confirmée lorsqu'une table sensible ne dispose pas d'une description métier suffisante ou qu'aucun Data Owner responsable n'est identifié.

Il ne faut pas confondre table_owner dans Unity Catalog et Data Owner métier : le premier est un propriétaire technique, le second porte la responsabilité fonctionnelle de la donnée.

### Action corrective ACT-04 :

- Organiser une revue avec les Data Owners.

- Faire valider la cartographie L01.

- Renseigner les finalités et classifications.

- Compléter ref_data_owners.

Ajouter les commentaires SQL nécessaires.

<img width="1041" height="423" alt="image" src="https://github.com/user-attachments/assets/b1348ac6-1a1d-431c-b869-8c3f69eef8bf" />

>
     --Exemple de correction dans Databricks 
     COMMENT ON TABLE
     catalog_name.schema_name.customers
     IS 'Table contenant les informations personnelles des clients, utilisée pour la gestion de la relation client.';
>


>
     --Pour le Data Owner, si vous retenez une convention de tagging
     ALTER TABLE
     catalog_name.schema_name.customers
     SET TAGS ('data_owner' = 'customer_management');
>
La valeur doit correspondre à un responsable métier reconnu dans votre référentiel de gouvernance.


## Condition de déclaration de l'anomalie :

L'anomalie ANO-05-Tables PII sans description et sans owners est confirmé si:

L'anomalie est confirmée lorsqu'une table sensible ne dispose pas d'une description métier suffisante ou qu'aucun Data Owner responsable n'est identifié.

Il ne faut pas confondre table_owner dans Unity Catalog et Data Owner métier : le premier est un propriétaire technique, le second porte la responsabilité fonctionnelle de la donnée.

## Éléments de preuve à conserver :

- Résultats synthese metadata
- Resultat tables sans commentaires
- Résultats des tables PII
- Résultats des tables sans owners


> [!IMPORTANT]
> 
> # Conclusion :

**A la phase de pré-audit nous avons recensé 3 tables critiques (raw_operator_badges, raw_supplier_contacts, raw_telemetry_vehicules_test) contenant:**

- **Des données PII (badges, IBAN/emails fournisseurs, VIN/GPS)s**.
- **n'ont ni description (COMMENT)**
- **ni Data Owner métier déclaré**

Ces informations de pré-audit doivent être renseigné manuellement dans l'onglet 09_Registre_Anomalies et présenté aux métiers pour validation.
Si l'anomalie ANO-05-Tables PII sans description et sans owners est confirmé.Il faut enregistrer l'information dans ref_anomalies_registre en renseignant simplement anomaly_id, detection_key, impacted_asset, action_owner et status — les champs par défaut (catégorie, sévérité, risque, action type, modèle SQL) remontent automatiquement depuis ref_catalogue_anomalies. Après exécution des requêtes on génère le fichier Excel.

**Risques réglementaires :** Impossibilité d'auditer la finalité de traitement (Registre RGPD Art. 30).

**Actions de correction:** Transférer la propriété de toutes les tables/schémas de production vers les groupes Entra ID (`GRP_DBX_DATA_ENGINEERS` / `GRP_DBX_STEWARDS_PROD`), basculer le job-115 sur un Service Principal et compléter les `COMMENT` SQL.

**Commande SQL:** ALTER TABLE ... SET OWNER TO `GRP_DBX_STEWARDS_PROD`; COMMENT ON TABLE ...;
