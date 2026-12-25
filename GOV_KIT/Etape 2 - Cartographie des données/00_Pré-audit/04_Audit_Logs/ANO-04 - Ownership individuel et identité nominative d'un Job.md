# ANO-04 — Ownership individuel et identité nominative d'un Job

## A- Anomalie recherchée :

## B- Actifs:

- Table: 
- Job : 

## C- Objectif de gouvernance

Dans le cadre de la gouvernance Databricks, le contrôle ANO-04 vise à identifier les tables et les Jobs dont la gestion ou l'exécution repose sur une identité individuelle (compte nominatif d'un collaborateur), plutôt que sur une identité technique ou fonctionnelle.

L'objectif est de garantir trois principes fondamentaux :

## D- Principe de gouvernance:

1- Continuité d'exploitation : éviter qu'un Job ou une table devienne inaccessible ou non administrable à la suite du départ d'un collaborateur, d'une désactivation de compte ou d'un changement d'équipe.

2- Séparation des responsabilités : distinguer le propriétaire des ressources, le responsable fonctionnel et l'identité utilisée pour exécuter les traitements.

3- Indépendance vis-à-vis des comptes personnels : privilégier les Service Principals (identités techniques) pour les traitements automatisés plutôt que les comptes utilisateurs nominatifs.

Le contrôle doit porter sur deux dimensions distinctes :

- Ownership individuel : identifier les tables et les Jobs dont le propriétaire est un utilisateur nominatif.

- Identité nominative d'exécution : identifier les Jobs qui s'exécutent avec les droits et l'identité d'un utilisateur individuel.

Il est important de ne pas confondre ces deux notions : un Job peut appartenir à un Service Principal tout en étant exécuté avec une autre identité, et inversement.

ANO-04 est confirmée si :

- le propriétaire de la table est un utilisateur individuel ;

- le Job dépend d'une identité nominative ;

aucune identité technique pérenne n'est définie pour son exécution.

**Périmètre et techniques d'investigation**

Je recommande de réaliser le contrôle avec trois techniques complémentaires.

<img width="787" height="202" alt="image" src="https://github.com/user-attachments/assets/77af1880-451d-46a1-87b7-f5455a0ed920" />


**2.1. Identification des tables avec ownership individuel**

Technique 1 — Consultation manuelle via Catalog Explorer

Dans Databricks Workspace :

1- Ouvrir Catalog Explorer.

2- Sélectionner le catalogue concerné.

3- Parcourir les schémas.

4- Sélectionner une table.

5- Consulter les informations de la table et notamment son propriétaire (Owner).

6- Identifier si le propriétaire correspond :

- À un utilisateur nominatif : prenom.nom@entreprise.com.

- À un Service Principal : identifiant applicatif ou identité technique.

- À un groupe : groupe fonctionnel ou technique.


<img width="1134" height="660" alt="image" src="https://github.com/user-attachments/assets/87d671ed-d574-4e1b-919c-024983c9b486" />


**Éléments à collecter :**

- Nom du catalogue

- Nom du schéma

- Nom de la table

- Type d'objet (table, vue, etc.)

- Owner

- Type d'identité du propriétaire

- Date de dernière modification

- Responsable fonctionnel de la donnée, si connu

Point de vigilance : le propriétaire d'une table ne doit pas être confondu avec les utilisateurs qui disposent de droits SELECT, MODIFY ou MANAGE.

**2.2. Identification des tables avec une requête SQL**

Unity Catalog expose les métadonnées des objets dans INFORMATION_SCHEMA.TABLES.

La vue system.information_schema.tables permet de rechercher les objets visibles à l'échelle du metastore. Elle expose notamment les informations de propriétaire et de création. 

**Requête SQL 1 — Inventaire des tables et identification des propriétaires**

>
     SELECT
         table_catalog,
         table_schema,
         table_name,
         table_type,
         table_owner,
         created_by,
         last_altered,
         last_altered_by
     FROM system.information_schema.tables
     ORDER BY
         table_catalog,
         table_schema,
         table_name;
>

### Résultat attendu:

<img width="1802" height="278" alt="image" src="https://github.com/user-attachments/assets/72ed9b29-7c9c-4ed8-a73e-fd188e580409" />

**Requête SQL 2 — Identification des tables appartenant à des utilisateurs nominatifs**

>
     SELECT
         table_catalog,
         table_schema,
         table_name,
         table_type,
         table_owner,
         created_by,
         last_altered,
         last_altered_by
     FROM system.information_schema.tables
     WHERE
         table_owner LIKE '%@%'
     ORDER BY
         table_owner,
         table_catalog,
         table_schema;
>

### Résultat attendu:

<img width="1809" height="197" alt="image" src="https://github.com/user-attachments/assets/1107552e-aeb5-4865-8c98-9ddcecc0f640" />

Cette deuxième requête constitue un premier filtre pour détecter les propriétaires utilisant des adresses électroniques nominatives.

Attention : le filtre LIKE '%@%' est une heuristique. Il doit être complété par une comparaison avec le référentiel des utilisateurs et des Service Principals de votre organisation.

**Requête SQL 3 — Synthèse des tables par propriétaire**

>
     SELECT
         table_owner,
         COUNT(*) AS nombre_tables
     FROM system.information_schema.tables
     GROUP BY table_owner
     ORDER BY nombre_tables DESC;
>

### Résultat attendu:

<img width="447" height="362" alt="image" src="https://github.com/user-attachments/assets/f4147d24-8c22-4f75-8644-3f8c7f95e427" />

Cette synthèse permet de repérer les propriétaires individuels concentrant un nombre important de tables.

**Requête indicative indivuduelle :**

>
    DESCRIBE TABLE EXTENDED
    prod_manufacturing.silver_qualite.non_conformites_ligne;
>

### Résultat attendu:

<img width="919" height="542" alt="image" src="https://github.com/user-attachments/assets/02f66e08-d4ff-4cf1-818a-0b2de3f7a642" />


> [!IMPORTANT]
> 
> ## Conclusion partielle:
> ### Tables détenues par des comptes nominatifs

Nous pouvons à présent identifier les tables détenues par des comptes nominatifs. Nous pouvons remplir les informations(liste des tables détenues par des comptes nominatifs) de la ligne ANO 4 dans l'onglet l'onglet 09_Registre_Anomalies du fichier excel.
Table X et Y détenues par un compte nominatif (user.jean.dupont@auto-eti.fr).

**Risques réglementaires :** Rupture de service en cas de départ/mutation ; non-conforme aux standards UC.

**Action corrective :** Transférer la propriété de toutes les tables/schémas de production vers les groupes Entra ID (`GRP_DBX_DATA_ENGINEERS` / `GRP_DBX_STEWARDS_PROD`)

**Commande SQL:** ALTER TABLE ... SET OWNER TO `GRP_DBX_STEWARDS_PROD`; COMMENT ON TABLE ...;


La recherche d'anomalies se poursuit avec les jobs exécutés sous son identité au lieu d'un groupe Entra ID et d'un Service Principal.

**2.3. Identification des Jobs avec ownership individuel**

Technique 1 — Consultation manuelle dans Databricks Workflows

Dans le Workspace Databricks :

1- Ouvrir Workflows.

2- Accéder à la liste des Jobs.

3- Sélectionner un Job.

4- Consulter ses paramètres et ses permissions.

5- Identifier :

- Le créateur du Job (Creator).

- Le propriétaire actuel (Owner).

- L'identité d'exécution (Run as).

Les utilisateurs ou groupes disposant de droits de gestion.


<img width="990" height="805" alt="image" src="https://github.com/user-attachments/assets/ec97e81a-25f6-4e79-b0d5-5d278e4edd81" />

<img width="1118" height="608" alt="image" src="https://github.com/user-attachments/assets/98b078e2-9253-4b4d-909c-de1024afffa8" />

<img width="1400" height="571" alt="image" src="https://github.com/user-attachments/assets/cc0bc95b-c11f-4809-8301-a3e100726f2a" />

<img width="935" height="299" alt="image" src="https://github.com/user-attachments/assets/66283c0f-9063-4f71-8a93-0d31dc878e3a" />

**2.4. Identification des Jobs avec une requête SQL**

Databricks met à disposition les tables système system.lakeflow.jobs, qui permettent d'obtenir des informations sur les Jobs créés dans le compte.

Cette table permet notamment d'identifier :

- Le nom du Job.

- Son identifiant.

- Le Workspace concerné.

- Le créateur du Job.

- L'identité utilisée pour son exécution (run_as_user_name).

- La date de dernière modification.

Elle conserve également l'historique des modifications (SCD2). Il faut donc sélectionner la version la plus récente de chaque Job.

**Requête SQL 4 — Inventaire des Jobs et de leurs identités**

>
     WITH jobs_latest AS (
         SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY workspace_id, job_id
            ORDER BY change_time DESC
        ) AS rn
         FROM system.lakeflow.jobs
     )

    SELECT
    workspace_id,
    job_id,
    name AS job_name,
    creator_user_name,
    run_as_user_name,
    run_as,
    change_time AS last_modified,
         CASE
             WHEN run_as_user_name LIKE '%@%'
               THEN 'IDENTITE NOMINATIVE'
             WHEN run_as_user_name IS NULL
            THEN 'IDENTITE NON RENSEIGNEE'
          ELSE 'IDENTITE TECHNIQUE OU GROUPE A VERIFIER'
      END AS run_as_classification
     FROM jobs_latest
    WHERE rn = 1
    AND delete_time IS NULL
    ORDER BY run_as_classification, job_name;
  
>


<img width="933" height="388" alt="image" src="https://github.com/user-attachments/assets/de3ab4f7-6f3e-44dd-8308-7582a3a55bca" />


**Requête SQL 5 — Identifier uniquement les Jobs exécutés avec un compte nominatif**


>
    WITH jobs_latest AS (
        SELECT
         *,
         ROW_NUMBER() OVER (
             PARTITION BY workspace_id, job_id
             ORDER BY change_time DESC
         ) AS rn
        FROM system.lakeflow.jobs
     )

     SELECT
     workspace_id,
     job_id,
     name AS job_name,
     creator_user_name,
     run_as_user_name,
     change_time
    FROM jobs_latest
    WHERE rn = 1
     AND delete_time IS NULL
     AND run_as_user_name LIKE '%@%'
     ORDER BY run_as_user_name;
>

Cette extraction constitue la liste prioritaire des Jobs à analyser dans le cadre du contrôle ANO-04.


**2.5. Vérification complémentaire avec la Jobs AP**

Pour compléter les requêtes SQL, il est recommandé d'utiliser l'API Databricks Jobs.

Deux opérations sont particulièrement utiles :

- GET /api/2.2/jobs/list : récupérer la liste des Jobs.

- GET /api/2.2/jobs/get?job_id={job_id} : récupérer les informations détaillées d'un Job.

Les informations à examiner sont :

- creator_user_name : créateur.

- run_as_user_name : identité effective d'exécution.

- run_as.user_name : compte utilisateur configuré.

- run_as.service_principal_name : identité technique configurée.

- settings.name : nom du Job.

La Jobs API permet de compléter les informations qui ne sont pas directement disponibles dans les tables système.

**3. Vérification de l'identité des propriétaires**

Une fois les tables et les Jobs identifiés, il faut vérifier si les identités sont réellement individuelles ou techniques.

Je recommande de comparer les identités extraites avec le référentiel des identités Databricks et celui de l'Active Directory / Microsoft Entra ID.

<img width="933" height="561" alt="image" src="https://github.com/user-attachments/assets/8f096a02-063a-43e1-be98-b81d5444ca65" />


**4. Contrôle complémentaire : vérifier les permissions des tables**

L'ownership individuel n'est pas le seul risque. Il faut également identifier les tables dont les droits de gestion sont attribués à des utilisateurs individuels.

La vue TABLE_PRIVILEGES permet d'examiner les privilèges accordés aux différents utilisateurs et groupes.

**Requête SQL 6 — Identification des permissions nominatives**
>
     SELECT
         table_catalog,
         table_schema,
         table_name,
         grantee,
         privilege_type,
         grantor
     FROM system.information_schema.table_privileges
     WHERE grantee LIKE '%@%'
     ORDER BY
         grantee,
         table_catalog,
         table_schema,
         table_name;
>

Cette requête permet de détecter les utilisateurs nominatifs disposant de permissions sur les tables.

Attention : les résultats de INFORMATION_SCHEMA sont soumis aux permissions de l'utilisateur qui exécute la requête. Pour un audit exhaustif, il faut utiliser un compte d'audit disposant des droits nécessaires et compléter avec SHOW GRANTS ou Catalog Explorer.

<img width="802" height="561" alt="image" src="https://github.com/user-attachments/assets/4d6e8f34-94fe-44b0-beae-6fbb3a60755f" />

<img width="1036" height="574" alt="image" src="https://github.com/user-attachments/assets/1adb8bf6-9842-44b4-aafb-d179054fab02" />

**6. Critères de conformité et recommandations**

<img width="1091" height="299" alt="image" src="https://github.com/user-attachments/assets/ed447f40-d0ee-428f-8e97-d83b36c3f1c1" />

Voici les règles que je recommande d'appliquer pour évaluer ANO-04.

<img width="1091" height="299" alt="image" src="https://github.com/user-attachments/assets/85809f4d-efef-4e07-9bcd-4ed2b0c00023" />

Attention : un propriétaire de type groupe peut être acceptable uniquement si la gouvernance Databricks et les responsabilités de ce groupe sont clairement définies. De même, le statut Service Principal ne garantit pas à lui seul la conformité.

**7. Plan d'action de remédiation**

Pour chaque anomalie identifiée, je recommande les actions suivantes :

1- Identifier le propriétaire individuel de la table ou du Job.

2- Identifier le responsable fonctionnel et l'équipe responsable de la ressource.

3- Créer ou sélectionner un Service Principal dédié au domaine ou à l'application.

4- Transférer l'ownership des tables et des Jobs vers l'identité technique appropriée, lorsque cela est possible.

5- Configurer le Run as du Job avec le Service Principal.

6- Attribuer les permissions minimales nécessaires au Service Principal.

7- Tester l'exécution du Job et vérifier les accès aux données.

8- Documenter la responsabilité opérationnelle et la procédure de reprise.

Pour les tables Unity Catalog, le transfert de propriété peut être réalisé avec :

>
     ALTER TABLE
        finance.reporting.ventes_mensuelles
     OWNER TO `spn-databricks-prod`;
>

Pour les Jobs, le changement de propriétaire et le changement de Run as sont deux opérations distinctes à traiter et à vérifier dans les paramètres et permissions du Job.

<img width="1073" height="398" alt="image" src="https://github.com/user-attachments/assets/d675d8f4-8de7-45a7-a72b-282e82d6717d" />

<img width="957" height="804" alt="image" src="https://github.com/user-attachments/assets/52f28b12-6d4b-4132-b32b-86b430dc5715" />

**10. Points d'attention techniques**

Quelques limites doivent être prises en compte lors de la réalisation de cet audit :

- system.information_schema concerne les objets Unity Catalog et ne couvre pas les objets du metastore historique hive_metastore. 

Databricks on AWS

- Les tables system.lakeflow.jobs couvrent les données de la région concernée et disposent d'une rétention standard de 395 jours. 

Databricks on AWS

- Les colonnes creator_user_name et run_as_user_name ne sont pas renseignées pour certaines anciennes versions historiques des Jobs.

- L'ownership actuel d'un Job doit être confirmé dans ses permissions : le créateur n'est pas nécessairement son propriétaire actuel.

- Il faut distinguer les utilisateurs, les Service Principals et les groupes à partir du référentiel IAM, plutôt que de se limiter à une analyse du format des identifiants.

**Conclusion pour le projet de gouvernance**

Pour le contrôle ANO-04, je préconise une approche combinant SQL + consultation manuelle + vérification IAM.

Les requêtes SQL permettent de construire rapidement un inventaire global des tables et des Jobs et d'identifier les identités nominatives. La consultation manuelle et la Jobs API permettent ensuite de confirmer les propriétaires réels et les configurations d'exécution.

1- Le livrable final doit permettre de répondre à quatre questions :

2- Quelles tables appartiennent à des utilisateurs nominatifs ?

3- Quels Jobs appartiennent à des utilisateurs nominatifs ?

4- Quels Jobs s'exécutent avec des comptes personnels ?

Quelles ressources doivent être transférées vers des identités techniques pour garantir la continuité d'exploitation ?
**Action ACT-03 :** transfert de propriété vers une identité de groupe appropriée et migration du job vers un Service Principal.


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
