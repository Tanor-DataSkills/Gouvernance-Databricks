# Initialisation de ref_anomalies_registre et ref_plan_actions avant 00_socle.sql

L'objectif est de construire un état initial de gouvernance vérifiable, à partir des informations du Account Databricks, des métadonnées Unity Catalog, des permissions, des bindings des workspaces et des journaux d'audit.

Nous devons créer un dossier de pré-audit contenant :

1- Les extractions SQL brutes

- Les captures d'écran des configurations Databricks

- Les résultats des contrôles

- Le registre initial des anomalies

- Le plan d'actions proposé

La liste des points restant à valider avec les métiers et les administrateurs.


Je recommande de ne pas exécuter directement les deux MERGE fournis sans une étape préalable de détection et de qualification.

### Préparer l'environnement de diagnostic

Il faut des Contrôles préalables avant toute requête :

- Vérifier que le compte dispose des privilèges de consultation nécessaires.

- Identifier le metastore Unity Catalog associé aux workspaces.

- Vérifier la disponibilité des catalogues prod_manufacturing, prod_rd_qualite et prod_governance.

- Vérifier que les tables système nécessaires sont activées et accessibles.

- Conserver les preuves : captures d'écran, résultats SQL, identifiants de jobs et horodatages.

Exécuter d'abord :
Dans un notebook Databricks SQL ou un notebook Python avec SQL Warehouse / cluster compatible Unity Catalog :

>
    -- 1. Identifier le contexte courant
    SELECT
        current_catalog() AS current_catalog,
        current_schema() AS current_schema,
        current_user() AS current_user;
        current_timestamp() AS audit_timestamp;

    -- 2. Vérifier les catalogues accessibles
    SHOW CATALOGS;

    -- 3. Identifier les schémas du catalogue cible
    SHOW SCHEMAS IN prod_manufacturing;

    -- 4. Vérifier les droits de l'identité courante
    SHOW GRANTS ON CATALOG prod_manufacturing;
   
>

Il faut également vérifier les autorisations de consultation des vues système (system.access, system.information_schema, etc.). L'absence de résultats n'est pas nécessairement une preuve d'absence d'anomalie : elle peut traduire un manque de droits ou de couverture des journaux.


Il faut distinguer trois opérations :

- ### Détecter : identifier les anomalies réellement présentes dans Databricks.

- ### Qualifier : confirmer leur criticité, leur périmètre, leur propriétaire et les preuves associées.

- ### Initialiser : enregistrer les anomalies confirmées dans ref_anomalies_registre, puis créer les actions correctives dans ref_plan_actions.

Les huit anomalies ANO-01 à ANO-08 constituent une bonne base de départ. Toutefois, les descriptions fournies sont des hypothèses de détection à confronter à l'environnement réel : elles ne prouvent pas, à elles seules, que les huit anomalies existent encore.


<img width="975" height="520" alt="image" src="https://github.com/user-attachments/assets/a1125888-e609-4cd6-b677-174881f0917e" />


### ANO-01 — Permission SELECT sur le groupe account users

**A- Anomalie recherchée :** 

Identifier toute attribution directe ou héritée du privilège SELECT au groupe système `account users` sur les schémas et tables des catalogues de production Databricks.

**Actif concerné:** Contrôle à faire sur toutes les tables de Prod (`bprod_manufacturing.bronze_mes.raw_operator_badges`)

**B- Objectif de gouvernance**

Le groupe `account users` regroupe par défaut l’ensemble des identités rattachées au compte Databricks, tout utilisateur authentifié disposant d’un accès au catalogue/schéma peut lire raw_operator_badges (matricules, identités/badges d’opérateurs) ainsi que les autres tables du schéma Bronze.

La recherche doit se faire sur tous les schémas et tables du ou des catalogues Prod.

L'objectif est de garantir le principe du moindre privilège, limiter l'accès aux données personnelles des opérateurs et assurer la conformité aux exigences RGPD, notamment les articles 5 et 32:

- C01 : maîtriser les habilitations et limiter les accès aux identités autorisées.

- C03 : protéger les données personnelles par des politiques d'accès et de masquage.

- RGPD : garantir la confidentialité et la minimisation des accès (articles 5 et 32).

**Principe de gouvernance:** Principe du moindre privilège

**C- Consultation manuelle**

Dans Databricks :

1- Ouvrir **Catalog Explorer**

2- Sélectionner **le catalog `prod_manufacturing` → Permissions**

Si le groupe account users dispose d'un privilège SELECT directement attribué au catalogue `prod_manufacturing` alors c'est suspect. La présence de cette permission nécessite une investigation complémentaire au niveau des schémas et des tables.

3- Ouvrir **le schéma `bronze_mes` → Permissions**

S'il y'a une attribution directe du privilège SELECT au groupe account users sur le schéma bronze_mes alors cette permission est particulièrement sensible car elle peut donner accès à l'ensemble des tables et vues du schéma, sous réserve des autres privilèges requis et des éventuelles politiques de sécurité.
L'exposition ne se limite donc pas nécessairement à la table raw_operator_badges, elle peut concerner toutes les tables du schéma.

Si le groupe account users dispose d'un privilège SELECT attribuée au schéma `bronze_mes` alors l'anomalie est détectée; ce qui constitue un écart au principe du moindre privilège.

4- Sélectionner **la table `raw_operator_badges` → Permissions**

Cette troisième source permet de confirmer que la permission SELECT est effective au niveau de la table raw_operator_badges par héritage du schéma parent.

Cette table est particulièrement sensible puisqu'elle peut contenir des informations sensibles relatives aux opérateurs. La présence de SELECT pour account users expose potentiellement ces données à un ensemble trop large d'utilisateurs. La présence de l'anomalie ANO-01 — Permission SELECT sur le groupe account users est donc confirmée dans la table `raw_operator_badges`.


<img width="891" height="516" alt="image" src="https://github.com/user-attachments/assets/6779f660-4ed0-419e-8d97-eba6f9202593" />

Pour un diagnostique généralisé de cet anomalie ne limitant pas le contrôle à `bronze_mes`, mais de vérifier tous les schémas et toutes les tables des catalogues de production on utilise une requête SQL.

## D- Diagnostic SQL :

Exemple de requête SQL de contrôle général :
Attention à bien renseigner le catalog_name

>
     SELECT
         catalog_name,
         schema_name,
         table_name,
         grantee,
         privilege_type,
         inherited_from
     FROM system.information_schema.table_privileges
     WHERE LOWER(grantee) = 'account users'
       AND privilege_type = 'SELECT'
       AND catalog_name LIKE 'prod%'
     ORDER BY
         catalog_name,
         schema_name,
         table_name;
>

### Résultat attendu:

<img width="975" height="222" alt="image" src="https://github.com/user-attachments/assets/7b6242d4-dfca-4477-b697-6fca8fed5e17" />

### Interprétation

Cette extraction permet d'étendre le contrôle à plusieurs catalogues et schémas de production.

Elle permet notamment de :

- Identifier les tables concernées.

- Recenser les catalogues et schémas exposés.

- Déterminer les objets nécessitant une investigation.

- Constituer un inventaire des permissions à corriger.

Il faudra compléter cette extraction par les contrôles des privilèges hérités et des éventuelles permissions de niveau supérieur.

### Synthèse des résultats par source

Voici un exemple de tableau de consolidation à intégrer dans votre dossier d'audit qui recense toutes les tables victimes de cet anomalie qui servira de base pour l'initialisation dans le registre anomalie. Cette sortie nous permettra de commencer l'initialisation en remplissant ANO-01 comme valeur dans prod_governance.registry.ref_anomalies_registre de 00_socle.sql et dans le futur remplir les valeur la cellule **Actif(s) Impacté(s) ou liste des tables impactés** du livrable excel.

<img width="915" height="281" alt="image" src="https://github.com/user-attachments/assets/ac8f49e3-246c-43e0-ad03-05d094a13474" />

Exemple de requête SQL de contrôle ciblé(par schéma et par table) :
>
     SHOW GRANTS ON SCHEMA
     prod_manufacturing.bronze_mes;
>

Vérifier ensuite les permissions sur les tables sensibles :

>
     SHOW GRANTS ON TABLE
     prod_manufacturing.bronze_mes.raw_operator_badges;
>

Vérification des données personnelles

>
    DESCRIBE TABLE EXTENDED
    prod_manufacturing.bronze_mes.raw_operator_badges;
>

Puis examiner les colonnes :
>
    DESCRIBE TABLE
    prod_manufacturing.bronze_mes.raw_operator_badges;
>

**Critères permettant de conclure à l'anomalie**

La présence de SELECT sur le schéma `bronze_mes` pour account users constitue donc un indicateur majeur de l'anomalie recherchée.

La table `raw_operator_badges` est particulièrement sensible si elle contient des matricules, identifiants ou informations permettant d'identifier les opérateurs.

Pour conclure formellement à la présence de l'ANO-01, les éléments suivants doivent être réunis :

- Le principal account users est identifié dans les permissions Unity Catalog.

- Le privilège SELECT lui est attribué directement ou indirectement.

- La permission concerne un catalogue, un schéma ou une table du périmètre de production.

- La permission permet effectivement d'accéder à des données du périmètre contrôlé, compte tenu des autres privilèges et politiques applicables.

- Les données concernées présentent un enjeu de confidentialité, notamment des données permettant d'identifier les opérateurs.

**Point important :** la seule présence de SELECT dans une ligne de permissions ne suffit pas toujours à démontrer qu'un utilisateur peut effectivement interroger une table. Il faut vérifier les conditions cumulatives d'accès, notamment USE CATALOG, USE SCHEMA, les éventuelles restrictions et les politiques de masquage ou de filtrage.

**Preuve à conserver :**

- Capture d'écran des permissions de la table.

- Liste des bénéficiaires disposant de SELECT.

- Identification du caractère direct ou hérité du privilège.

**Action ACT-01 :** révocation de la permission trop large et attribution aux groupes autorisés.

Attention : vérifier les héritages de permissions et les autres grants avant toute révocation.

Exemple de correction à envisager, après validation des impacts par les responsables de données :
>
    REVOKE SELECT
    ON SCHEMA prod_manufacturing.bronze_mes
    FROM `account users`;
>

Cette commande est illustrative : si le droit provient du catalogue, il faut corriger l'attribution au niveau du catalogue. Si le droit est attribué directement aux tables, ces attributions doivent également être traitées.

**Dossier de preuves à conserver**

Pour rendre le contrôle auditable et reproductible, je recommande de conserver :

- Capture 01 : permissions du catalogue de production.

- Capture 02 : permissions du schéma bronze_mes.

- Capture 03 : permissions de la table raw_operator_badges.

- Capture 04 : résultat de l'extraction SQL globale.

- Capture 05 : permissions après remédiation.

- Capture 06 : résultat du contrôle de non-régression.


### ANO-02 — Binding PROD vers workspace UAT

**A- Anomalie recherchée :** 

Accès non autorisé aux données de production depuis un environnement de recette.

**Actif concerné:** ws-auto-uat → prod_manufacturing

**B- Objectif de gouvernance**

Assurer l'étanchéité entre les environnements DEV, UAT et PROD. Empêcher la consultation des données de production depuis les environnements de recette.

**Principe de gouvernance:** Principe d'étanchéité entre les environnements

**C- Consultation manuelle :**

**Dans Account Console :**

L'objectif est de voir d'abord quel metastore est lié au workspace ws-auto-uat

1- Ouvrir **Workspaces**

2- Sélectionner **ws-auto-uat**

3- Identifier son **workspace ID**

4- Consulter **les paramètres Unity Catalog** et **les associations de metastore**

Exemple de sortie pour ws-auto-uat:

<img width="911" height="779" alt="image" src="https://github.com/user-attachments/assets/cceee4f4-c44a-41c1-8932-9a9c7d74df45" />


**Explication et interprétation :**

Ces informations obtenues depuis Account Console permettent d'identifier le workspace UAT et son rattachement à Unity Catalog.

La sortie simulée indique que le workspace ws-auto-uat est associé au metastore metastore-prod-001, supposé être le metastore utilisé pour les données de production.

Ce rattachement constitue un premier indice de risque, mais ne suffit pas à lui seul à démontrer une exposition des données PROD.

En effet, plusieurs workspaces peuvent légitimement partager un même metastore Unity Catalog. L'isolation des accès est notamment assurée par les Workspace bindings.

**Conclusion 1 :** Présence d'un rattachement potentiellement sensible entre le workspace UAT et le metastore de production. Une vérification des bindings est nécessaire.

**Dans Catalog Explorer :**

L'objectif est de voir quels autres workspace peut accéder aux catalogues qui sont dans le workspace Prod et avec quels type d'autorisations.

1- Sélectionner le catalog de production **prod_manufacturing**

2- Consulter **les paramètres de Workspace bindings** depuis l'onglet workspace


<img width="1175" height="398" alt="image" src="https://github.com/user-attachments/assets/6b01aa03-7a1a-49d5-b7f9-d5058fbae4a7" />


3- On peut aussi rechercher **ws-auto-uat** si on le retrouve pas sur la liste

4- Vérifier si **le binding est en READ seule ou en READ & WRITE**

En consultant l'affichage on voit la liste des workspaces autorisés et leur niveau d'accès.

Pour renforcer la preuve, il est recommandé de conserver une capture de l'écran Workspace bindings du catalogue.

<img width="853" height="323" alt="image" src="https://github.com/user-attachments/assets/235d0bd5-9d52-4eaa-aa53-6d520dc73ffd" />


<img width="493" height="235" alt="image" src="https://github.com/user-attachments/assets/3c891059-b872-4368-9069-70a43aff2844" />


**Explication et interprétation :**

Ces informations obtenues depuis Catalog Explorer permettent de confirmer que le catalogue `prod_manufacturing` correspond bien à un catalogue de production.

La présence de ws-auto-uat dans la liste des Workspace bindings démontre que ce workspace est explicitement autorisé à accéder au catalogue.

Le niveau d'autorisation simulé est Read Only.

Cela signifie que le workspace UAT peut potentiellement consulter les données de production, mais ne peut pas les modifier via ce binding.

Il est important de distinguer :

Read Only : accès en lecture au catalogue depuis le workspace autorisé.

Read & Write : accès en lecture et en écriture au catalogue depuis le workspace autorisé.

Not bound : absence d'autorisation de binding pour ce workspace.

**Conclusion 2 :** Le workspace UAT dispose d'un binding explicite vers le catalogue PROD. Le mode Read Only limite les possibilités de modification, mais ne garantit pas l'étanchéité des données entre les environnements.


**D- Diagnostic SQL**

>
    DESCRIBE CATALOG EXTENDED
    prod_manufacturing;
>

Cette commande permet d'examiner les propriétés du catalogue, mais ne remplace pas la consultation des bindings au niveau Catalog Explorer ou des API d'administration.

**Synthèse des preuves et conclusions**

<img width="882" height="169" alt="image" src="https://github.com/user-attachments/assets/67bd5851-d7dd-4fb9-9115-63e79bac2ffd" />

**Preuve attendue :**

- Workspace : ws-auto-uat

- Catalog : prod_manufacturing

- Binding : READ_ONLY

**Action ACT-02 :** retirer le binding et mettre à disposition des données anonymisées dans uat_manufacturing.


**Recommandation de remédiation :**

- Supprimer le binding ws-auto-uat du catalogue prod_manufacturing, si aucun besoin métier exceptionnel et formellement approuvé ne le justifie.

- Vérifier les autres bindings des catalogues PROD afin d'identifier d'éventuelles expositions similaires.

- Contrôler les privilèges Unity Catalog (USE CATALOG, USE SCHEMA, SELECT, etc.).

- Vérifier les éventuels accès indirects via des groupes, des tables partagées ou d'autres mécanismes.

- Conserver une preuve après correction démontrant l'absence du workspace UAT dans les bindings du catalogue PROD.


### ANO-03 — Export CSV hors Unity Catalog

**A- Anomalie recherchée :**

**Actif concerné:** prod_rd_qualite.gold_tracabilite_pieces.genealogie_pieces_securite

**B- Objectif de gouvernance**

L'objectif de cette analyse est d'identifier les traitements Databricks qui permettent d'exporter des données hors Unity Catalog, en particulier les données sensibles telles que les VIN, et de déterminer qui a consulté les données, quel traitement a été exécuté, quelle ressource a été utilisée et si un fichier CSV a effectivement été généré ou téléchargé.
Garantir la traçabilité des consultations et des exports de données sensibles, notamment les VIN (Vehicle Identification Number), et empêcher leur extraction vers des emplacements non contrôlés par Unity Catalog.

Nous allons supposer qu'un Job Databricks identifié sous la référence nb-884 réalise potentiellement un export CSV de données sensibles hors du périmètre de gouvernance Unity Catalog pour montrer la méthode d'investigation.

**Principe de gouvernance:** Principe 

Il faut distinguer trois situations :

- Consultation de données hors Unity Catalog : un utilisateur accède à une table ou à un fichier sans passer par les mécanismes de gouvernance Unity Catalog.

- Génération d'un fichier CSV : un notebook ou un job transforme des données et produit un fichier CSV.

- Exfiltration effective : le fichier est téléchargé ou transféré en dehors de l'environnement Databricks.

Ces trois situations ne sont pas équivalentes. L'objectif est de construire une chaîne de preuves permettant de les corréler.

**C- Techniques d'investigation à utiliser**

Je recommande de mener l'analyse en cinq étapes.

**1- Identifier les événements d'audit**

Rechercher les accès utilisateurs, consultations de données, exécutions de notebooks et opérations de téléchargement dans system.access.audit.

**2- Identifier les notebooks concernés**

Examiner le code source et l'historique des notebooks pour rechercher les instructions de génération CSV.

**3- Identifier les jobs concernés**

Corréler les exécutions de jobs, leurs tâches, leurs utilisateurs et les notebooks exécutés.

**4- Rechercher les traces de stockage**

Examiner les écritures de fichiers CSV dans DBFS, les volumes, les stockages cloud et les emplacements externes.

**5- Vérifier les téléchargements**

Croiser les événements Databricks avec les journaux de stockage cloud, les journaux réseau et les éventuels téléchargements depuis l'interface.

**D- Ecrans et tables à consulter**

<img width="898" height="421" alt="image" src="https://github.com/user-attachments/assets/0322eb8b-cc33-4667-a986-b3c2acdb8ef9" />

**E- Requêtes SQL pour identifier les exports CSV**

Les requêtes suivantes sont des exemples directement adaptables dans Databricks SQL.

**Requête 1 — Rechercher les événements de téléchargement dans les audit logs**

C'est la première requête à implémenter.

Databricks documente notamment deux événements intéressants :

- `downloadLargeResults` : téléchargement de résultats de requêtes volumineux.

- `downloadPreviewResults` : téléchargement de résultats depuis un notebook ou le SQL Editor.

Ces événements peuvent notamment fournir le chemin du notebook, son identifiant, le type de fichier et l'identifiant de commande

>

     SELECT
           event_time,
           event_date,
           workspace_id,
           user_identity.email AS utilisateur,
           identity_metadata.run_by AS run_by,
           identity_metadata.run_as AS run_as,
           service_name,
           action_name,
           request_params['notebookId'] AS notebook_id,
           request_params['notebookFullPath'] AS notebook_path,
           request_params['commandId'] AS command_id,
           request_params['fileType'] AS file_type,
           source_ip_address,
           user_agent,
           response.statusCode AS status_code
     FROM system.access.audit
     WHERE event_date >= DATE_SUB(CURRENT_DATE(), 90)
    AND action_name IN (
      'downloadLargeResults',
      'downloadPreviewResults'
    )
    ORDER BY event_time DESC;
>

<img width="903" height="275" alt="image" src="https://github.com/user-attachments/assets/f337840b-9924-4c2e-aa60-53239e12330a" />

Cette requête permet de produire une liste d'utilisateurs et de notebooks associés à des téléchargements de résultats.

Attention : un téléchargement de résultats CSV est différent de la génération d'un fichier CSV dans un stockage cloud. Les deux mécanismes doivent être investigués.

**Requête 2 — Rechercher les événements d'un utilisateur particulier**

Cette requête permet de suivre l'activité d'un utilisateur humain identifié. Pour chaque utilisateur apparu dans la requête 1 on exécute la requête 2.


>
     SELECT
         event_time,
         user_identity.email AS utilisateur,
         service_name,
         action_name,
         request_params,
         source_ip_address,
         user_agent,
         identity_metadata
     FROM system.access.audit
     WHERE event_date >= DATE_SUB(CURRENT_DATE(), 90)
       AND LOWER(user_identity.email) = LOWER('user1@entreprise.com')
     ORDER BY event_time DESC;
>

<img width="925" height="361" alt="image" src="https://github.com/user-attachments/assets/188fc299-b392-4d08-a2c1-141106b8408a" />

**Requête 3 — Identifier les jobs susceptibles de produire des CSV**

On peut rechercher les jobs dont le nom ou la description contient des termes révélateurs.

>
     WITH latest_jobs AS (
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
         description,
         creator_id,
         tags,
         change_time
     FROM latest_jobs
     WHERE rn = 1
       AND delete_time IS NULL
       AND (
            LOWER(name) LIKE '%export%'
         OR LOWER(name) LIKE '%csv%'
         OR LOWER(name) LIKE '%extract%'
         OR LOWER(description) LIKE '%csv%'
         OR LOWER(description) LIKE '%export%'
       )
     ORDER BY change_time DESC;

>

<img width="967" height="353" alt="image" src="https://github.com/user-attachments/assets/d73682e6-fff5-41b8-bbda-05758bf1bb65" />


**Requête 4 — Identifier les exécutions des jobs**

Une fois les jobs suspects identifiés, il faut rechercher leurs exécutions.

>
     SELECT
         workspace_id,
         job_id,
         run_id,
         run_name,
         run_type,
         period_start_time AS debut_execution,
         period_end_time AS fin_execution,
         result_state
     FROM system.lakeflow.job_run_timeline
     WHERE period_start_time >= CURRENT_TIMESTAMP() - INTERVAL 90 DAYS
       AND job_id IN ('10001', '10002', '10003')
     ORDER BY period_start_time DESC;
>

<img width="870" height="271" alt="image" src="https://github.com/user-attachments/assets/fa5001c6-ca70-444d-8875-14f751ab10e4" />

**C- Consultation manuelle :**

<img width="927" height="551" alt="image" src="https://github.com/user-attachments/assets/2668f0b1-a3b9-47fc-b5df-9530d288756f" />

**Requête 5 — Identifier les tâches et notebooks associés aux jobs**

Pour retrouver les tâches composant un job :

>

     WITH latest_tasks AS (
         SELECT
             *,
             ROW_NUMBER() OVER (
                 PARTITION BY workspace_id, job_id, task_key
                 ORDER BY change_time DESC
             ) AS rn
         FROM system.lakeflow.job_tasks
     )
     SELECT
         workspace_id,
         job_id,
         task_key,
         depends_on_keys,
         change_time
     FROM latest_tasks
     WHERE rn = 1
       AND delete_time IS NULL
       AND job_id IN ('10001', '10002', '10003')
     ORDER BY job_id, task_key;
     
>

Les informations détaillées sur le type de tâche et la configuration du notebook doivent ensuite être examinées dans la définition du job, via l'interface Jobs & Workflows ou l'API Jobs.

Les exécutions des tâches peuvent également être examinées dans :

>
     SELECT *
     FROM system.lakeflow.job_task_run_timeline
     WHERE period_start_time >= CURRENT_TIMESTAMP() - INTERVAL 30 DAYS
       AND job_id = '10001'
     ORDER BY period_start_time DESC;
>

Les tables Lakeflow permettent ainsi de reconstituer les exécutions et leurs tâches.

**Requête 6 — Rechercher les opérations liées aux notebooks**

Il est utile de rechercher les événements d'exécution de notebooks pour construire une chronologie.

>
     SELECT
         event_time,
         user_identity.email AS utilisateur,
         service_name,
         action_name,
         request_params['notebookId'] AS notebook_id,
         request_params['notebookFullPath'] AS notebook_path,
         request_params['commandId'] AS command_id,
         request_params['clusterId'] AS cluster_id,
         request_params
     FROM system.access.audit
     WHERE event_date >= DATE_SUB(CURRENT_DATE(), 30)
       AND (
            LOWER(action_name) LIKE '%notebook%'
         OR LOWER(action_name) LIKE '%command%'
         OR LOWER(action_name) LIKE '%download%'
       )
     ORDER BY event_time DESC;
>

Cette requête sert à explorer les événements disponibles. Tous les événements ne contiennent pas nécessairement les mêmes paramètres.

**Complément indispensable : inspection du code source des notebooks(regarder le code directement)**

<img width="896" height="740" alt="image" src="https://github.com/user-attachments/assets/36f8324e-adc0-48a3-b68a-e34be496232e" />

Attention : la présence d'une instruction to_csv() ou write.csv() ne constitue pas une preuve d'exécution. Il faut la rapprocher de l'historique d'exécution et des traces de fichiers.

**Requête 7 — Identifier les accès aux tables Unity Catalog contenant des VIN**

Cette requête permet de rechercher les accès aux tables UC contenant potentiellement des données VIN.

>
     SELECT
         event_time,
         workspace_id,
         created_by AS utilisateur,
         entity_type,
         entity_id,
         entity_run_id,
         source_table_full_name,
         source_path,
         source_type,
         target_path,
         target_table_full_name,
         target_type
     FROM system.access.table_lineage
     WHERE event_date >= DATE_SUB(CURRENT_DATE(), 90)
       AND (
            LOWER(source_table_full_name) LIKE '%vin%'
         OR LOWER(source_table_name) LIKE '%vehicle%'
         OR LOWER(source_path) LIKE '%vin%'
       )
     ORDER BY event_time DESC;
>

<img width="865" height="236" alt="image" src="https://github.com/user-attachments/assets/df2be687-23eb-4da6-b1a6-f359345f8790" />


Cette requête permet d'identifier les lectures de tables UC et certaines destinations.

Elle ne permet pas de détecter systématiquement les lectures de tables Hive Metastore, les fichiers directement lus sur un stockage cloud ou les accès qui ne génèrent pas de lineage UC.

Il faut donc compléter par l'analyse des chemins de stockage et des journaux d'accès cloud.

**4. Comment identifier précisément les exports hors Unity Catalog ?**

C'est le point le plus important de l'analyse ANO-03.

Il ne suffit pas de chercher les mots CSV ou EXPORT dans les jobs. Il faut établir que la source de données n'est pas gouvernée par Unity Catalog et que le résultat est écrit ailleurs.

**A. Identifier les sources hors Unity Catalog**

Examiner les notebooks et jobs pour identifier les sources de données suivantes :

<img width="896" height="321" alt="image" src="https://github.com/user-attachments/assets/dd5482a5-95fb-456e-bfe4-9bde88ef597d" />

Il faut noter que les accès directs au stockage cloud ne sont pas automatiquement hors de toute gouvernance : ils peuvent être encadrés par les permissions IAM ou d'autres mécanismes. L'enjeu est de vérifier s'ils bénéficient effectivement des contrôles Unity Catalog.

**B. Identifier les destinations CSV**

Rechercher les instructions d'écriture dans les notebooks :

Exemple de code à examiner :

>
    # Lecture d'une table hors Unity Catalog
    df = spark.table("hive_metastore.default.vehicles")

    # Sélection des données sensibles
    df_vin = df.select("VIN", "MODEL", "COUNTRY")

    # Génération du fichier CSV
    df_vin.write \
        .mode("overwrite") \
        .option("header", "true") \
        .csv("dbfs:/mnt/export/vin_data")
>

<img width="902" height="243" alt="image" src="https://github.com/user-attachments/assets/575dbd9d-bb8a-463a-810b-8ec0efddfa1e" />

Ce notebook constitue un candidat sérieux pour l'analyse de gouvernance.

Il reste à vérifier son exécution, l'identité de son exécutant et la présence effective des fichiers dans la destination.

**C. Vérifier la présence effective des fichiers**

<img width="931" height="532" alt="image" src="https://github.com/user-attachments/assets/3d8d7c50-3723-4bb4-9d02-b1f41301a9ac" />

Pour compléter les éléments de preuve, examiner les journaux du stockage.


**5. Exemple de corrélation complète : démontrer un export CSV**

Voici un scénario fictif qui illustre les résultats attendus.


<img width="802" height="773" alt="image" src="https://github.com/user-attachments/assets/7ced9783-700e-4eb7-a29d-025c4ef669f2" />

Conclusion : un utilisateur a exécuté un job qui lit des données VIN hors Unity Catalog, produit un fichier CSV et a fait l'objet d'une opération de téléchargement.

Attention : les quatre événements doivent être réellement observés et corrélés. Le scénario ci-dessus est un exemple de démonstration, pas un résultat issu de votre environnement.

**6. Proposition de livrables pour l'analyse ANO-03**

**Preuve attendue :**

Je recommande de produire trois tableaux de restitution.


<img width="873" height="798" alt="image" src="https://github.com/user-attachments/assets/3423dddf-1baa-44eb-9323-0262320eacbd" />


Je recommande de distinguer quatre niveaux de conclusion :

- Niveau 1 — Suspect : le nom du job ou le code suggère un export CSV.

- Niveau 2 — Export identifié : le code exécuté et les logs démontrent une génération CSV.

- Niveau 3 — Export hors UC confirmé : la source et la destination sont identifiées et ne passent pas par UC.

- Niveau 4 — Exfiltration confirmée : un téléchargement ou transfert externe est corroboré par des journaux complémentaires.


**Action ACT-08 :** archivage des audit logs et remplacement du flux CSV par Delta Sharing.

### ANO-04 — Ownership individuel et identité nominative d'un Job


**A- Anomalie recherchée :**

**Actifs:**:

- Table: prod_manufacturing.silver_qualite.non_conformites_ligne

- Job : job-115

**B- Objectif de gouvernance**

Dans le cadre de la gouvernance Databricks, le contrôle ANO-04 vise à identifier les tables et les Jobs dont la gestion ou l'exécution repose sur une identité individuelle (compte nominatif d'un collaborateur), plutôt que sur une identité technique ou fonctionnelle.

L'objectif est de garantir trois principes fondamentaux :

**Principe de gouvernance:** 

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

Cette synthèse permet de repérer les propriétaires individuels concentrant un nombre important de tables.

**Requête indicative indivuduelle :**

>
    DESCRIBE TABLE EXTENDED
    prod_manufacturing.silver_qualite.non_conformites_ligne;
>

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

### ANO-05 — Tables PII sans description ni Data Owner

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
         comment AS table_description
     FROM system.information_schema.tables
     WHERE table_type = 'BASE TABLE'
       AND (
           comment IS NULL
           OR TRIM(comment) = ''
       );
>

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


>
     WITH pii_tables AS (
         SELECT DISTINCT
             catalog_name,
             schema_name,
             table_name
         FROM system.information_schema.column_tags
         WHERE LOWER(tag_name) = 'pii'
           AND LOWER(tag_value) = 'true'
     ),

     table_metadata AS (
         SELECT
             table_catalog,
             table_schema,
             table_name,
             comment
         FROM system.information_schema.tables
         WHERE table_type = 'BASE TABLE'
     ),

     owner_metadata AS (
         SELECT DISTINCT
           catalog_name,
           schema_name,
           table_name
         FROM system.information_schema.table_tags
         WHERE LOWER(tag_name) = 'data_owner'
           AND TRIM(tag_value) <> ''
     )

     SELECT
          t.table_catalog,
          t.table_schema,
          t.table_name,
          t.comment AS table_description,
          CASE
              WHEN t.comment IS NULL
                OR TRIM(t.comment) = ''
              THEN 'NON'
              ELSE 'OUI'
           END AS has_description,
          CASE
              WHEN o.table_name IS NULL
              THEN 'NON'
              ELSE 'OUI'
          END AS has_data_owner,
          'ANO-05' AS control_id,
          'HIGH' AS severity
      FROM table_metadata t

       INNER JOIN pii_tables p
           ON t.table_catalog = p.catalog_name
           AND t.table_schema = p.schema_name
           AND t.table_name = p.table_name

      LEFT JOIN owner_metadata o
          ON t.table_catalog = o.catalog_name
          AND t.table_schema = o.schema_name
          AND t.table_name = o.table_name

      WHERE
          (t.comment IS NULL OR TRIM(t.comment) = '')
          AND o.table_name IS NULL;
>
**Résultat attendu :**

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

**Action corrective ACT-04 :**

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

### ANO-06 — ANO_MISSING_RLS

Dans le cadre de votre projet de gouvernance Databricks, l'objectif est de vérifier que les utilisateurs ne peuvent consulter que les indicateurs OEE (Overall Equipment Effectiveness) des usines pour lesquelles ils disposent d'une habilitation.

Pour identifier l'anomalie ANO_MISSING_RLS, il faut vérifier concrètement si les mécanismes de sécurité Databricks empêchent un utilisateur d'accéder aux données d'une autre usine.

**La démarche repose sur deux approches complémentaires :**

- Consultation manuelle : examiner la configuration des tables, des vues, des permissions et des mécanismes de sécurité.

- Contrôles SQL : exécuter des requêtes permettant de détecter l'absence de filtrage et de démontrer qu'un utilisateur peut accéder aux données d'une usine non autorisée.

**A- Anomalie recherchée :** Absence de filtrage des données par usine

**Actif:** Tables: prod_manufacturing.gold_oee.fact_oee_journalier

**B- Objectif de gouvernance:**

Garantir qu'un utilisateur autorisé à consulter les indicateurs OEE d'une usine ne puisse pas consulter ceux des autres usines sans habilitation appropriée.

**Principe de gouvernance:** 

- Cloisonnement logique des données

- Contrôle d'accès au niveau des lignes

- Moindre privilège

- Ségrégation des périmètres industriels

<img width="1040" height="739" alt="image" src="https://github.com/user-attachments/assets/c422918b-2ac4-432f-907f-a4827ec05fdc" />

**C- Consultation manuelle :**
<img width="913" height="537" alt="image" src="https://github.com/user-attachments/assets/495a597a-9d82-449b-96c8-82e8f8b35d75" />

**Écran à consulter :**

- Catalog Explorer.

- prod_manufacturing.gold_oee.fact_oee_journalier.

- Permissions.

- Row Filters.

- ABAC / Policies.

Vérifier si les groupes des usines BRON et DOUAI peuvent consulter les données de l'autre usine.

**Preuve attendue :**

- Présence de groupes ayant SELECT.

- Absence de politique de filtrage effective sur code_usine.

- Absence d'une autre politique équivalente assurant le cloisonnement.

**Action :** déployer un Row Filter ABAC sur code_usine.

### ANO-07 — Dérive DEV / UAT / PROD


**A- Anomalie recherchée :**

**Actif:**

**B- Objectif de gouvernance**


**Principe de gouvernance:** Principe 

**C- Consultation manuelle :**
HAUTE · P1
<img width="930" height="748" alt="image" src="https://github.com/user-attachments/assets/e59600dd-4795-4b00-b1f2-e1f2dcb8181a" />

**Écran à consulter :**

- Catalog Explorer.

- Catalogs DEV, UAT et PROD.

- Tables raw_supplier_contacts et raw_operator_badges.

- Comparaison des colonnes et types SQL.

**Il faut identifier :**

- Tables absentes

- Colonnes manquantes

- Types divergents

- Colonnes sensibles non alignées

**Action ACT-05 :** industrialiser les promotions DDL avec Databricks Asset Bundles (DABs).

### ANO-08 — Parquet legacy et absence de rétention


**A- Anomalie recherchée :**

**Actif:**

**B- Objectif de gouvernance**


**Principe de gouvernance:** Principe 

**C- Consultation manuelle :**
<img width="931" height="559" alt="image" src="https://github.com/user-attachments/assets/0c821e5d-3130-4bbe-a346-4b673e2c6684" />

**Écran à consulter :**

- Catalog Explorer

- prod_rd_qualite.silver_homologation.dossiers_homologation_ue

- Table Details

- Type de table

- Format

- Storage location

- Table Properties

**Requêtes indicatives :**
>
    DESCRIBE TABLE EXTENDED
    prod_rd_qualite.silver_homologation.dossiers_homologation_ue;
>


>
    SHOW TBLPROPERTIES
    prod_rd_qualite.silver_homologation.dossiers_homologation_ue;
>


**Action ACT-07 :** migration Delta et mise en œuvre d'une politique de rétention documentée.

La conservation IATF de 15 ans et les obligations RGPD doivent être conciliées selon les catégories documentaires et les obligations légales applicables.

