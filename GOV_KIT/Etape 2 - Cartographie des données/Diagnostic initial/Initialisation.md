# Initialisation de ref_anomalies_registre et ref_plan_actions avant 00_socle.sql

L'objectif est de construire un état initial de gouvernance vérifiable, à partir des informations du Account Databricks, des métadonnées Unity Catalog, des permissions, des bindings des workspaces et des journaux d'audit.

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

**D- Diagnostic SQL :**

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

<img width="812" height="440" alt="image" src="https://github.com/user-attachments/assets/0375b381-493e-46b9-b4c9-fe7871c2b8dd" />


**Explication et conclusion :**

Cette extraction permet d'étendre le contrôle à plusieurs catalogues et schémas de production.

Elle permet notamment de :

- Identifier les tables concernées.

- Recenser les catalogues et schémas exposés.

- Déterminer les objets nécessitant une investigation.

- Constituer un inventaire des permissions à corriger.

Il faudra compléter cette extraction par les contrôles des privilèges hérités et des éventuelles permissions de niveau supérieur.

**Synthèse des résultats par source**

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

### ANO-04 — Ownership individuel


**A- Anomalie recherchée :**

**Actif:**

**B- Objectif de gouvernance**


**Principe de gouvernance:** Principe 

**C- Consultation manuelle :**
<img width="1134" height="660" alt="image" src="https://github.com/user-attachments/assets/87d671ed-d574-4e1b-919c-024983c9b486" />

**Écran à consulter :**

-  Catalog Explorer.

- Table non_conformites_ligne.

- Table Details / Owner.

- Workflows / Jobs.

- Job job-115.

**Vérifier :**

- Owner : user.jean.dupont@auto-eti.fr.

- Identité utilisée par le job.

- Existence d'un Service Principal dédié.

**Requête indicative :**

>
    DESCRIBE TABLE EXTENDED
    prod_manufacturing.silver_qualite.non_conformites_ligne;
>

**Action ACT-03 :** transfert de propriété vers une identité de groupe appropriée et migration du job vers un Service Principal.

### ANO-05 — Tables sans description ni Data Owner


**A- Anomalie recherchée :**

**Actif:**

**B- Objectif de gouvernance**


**Principe de gouvernance:** Principe 

**C- Consultation manuelle :**
HAUTE · P1
<img width="1204" height="752" alt="image" src="https://github.com/user-attachments/assets/cd4b52b5-cf99-4bba-b6f7-bfdba99f9cb1" />


**Écran à consulter :**

- Catalog Explorer.

- Tables : raw_operator_badges, raw_supplier_contacts, raw_telemetry_vehicules_test

- Table Details.

- Columns / Comments.

- Propriétaire métier dans le registre ref_data_owners.

Deux vérifications distinctes sont nécessaires :

1- Description SQL absente ou vide.

2- Data Owner absent du référentiel métier.

**Action ACT-04 :** revue avec les Data Owners et mise à jour de ref_data_owners.

### ANO-06 — Absence de Row Filter


**A- Anomalie recherchée :**

**Actif:**

**B- Objectif de gouvernance**


**Principe de gouvernance:** Principe 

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

