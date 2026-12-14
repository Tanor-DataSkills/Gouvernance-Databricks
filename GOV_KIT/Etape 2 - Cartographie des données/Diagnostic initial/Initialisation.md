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

**Actif:** Controle à faire sur toutes les tables de Prod (`bprod_manufacturing.bronze_mes.raw_operator_badges`)

**B- Objectif de gouvernance**

Le groupe `account users` regroupe par défaut l’ensemble des identités rattachées au compte Databricks, tout utilisateur authentifié disposant d’un accès au catalogue/schéma peut lire raw_operator_badges (matricules, identités/badges d’opérateurs) ainsi que les autres tables du schéma Bronze.

La recherche doit se faire sur tous les schémas et tables du ou des catalogues Prod.

L'objectif est de garantir le principe du moindre privilège, limiter l'accès aux données personnelles des opérateurs et assurer la conformité aux exigences RGPD, notamment les articles 5 et 32:

- C01 : maîtriser les habilitations et limiter les accès aux identités autorisées.

- C03 : protéger les données personnelles par des politiques d'accès et de masquage.

- RGPD : garantir la confidentialité et la minimisation des accès (articles 5 et 32).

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


### ANO-02 — Binding PROD vers UAT

<img width="912" height="497" alt="image" src="https://github.com/user-attachments/assets/faaaf19e-ea83-44db-bc0c-f91de9745e2d" />


**Écran à consulter :**

- Account Console.

- Workspaces.

- ws-auto-uat.

- Unity Catalog.

- Workspace bindings.

Vérifier si prod_manufacturing est accessible depuis ws-auto-uat avec un binding READ_ONLY.

Il s'agit d'une vérification au niveau Account / Unity Catalog : une requête SQL classique sur les tables métier ne suffit pas toujours à établir la configuration complète des bindings.

**Preuve attendue :**

- Workspace : ws-auto-uat.

- Catalog : prod_manufacturing.

- Binding : READ_ONLY.

**Action ACT-02 :** retirer le binding et mettre à disposition des données anonymisées dans uat_manufacturing.


### ANO-03 — Export CSV hors Unity Catalog

<img width="927" height="551" alt="image" src="https://github.com/user-attachments/assets/2668f0b1-a3b9-47fc-b5df-9530d288756f" />


**Écran à consulter :**

- System Tables.

- system.access.audit, si disponible.

- Historique des notebooks.

- Historique des jobs.

- Journaux d'accès aux données.

- Rechercher les événements concernant :

- L'utilisateur humain.

- Le notebook nb-884.

- La table genealogie_pieces_securite.

- Les opérations d'export ou de téléchargement.

**Preuve attendue :**

Evénement d'accès ou d'export corrélé à l'utilisateur et à la ressource.

Attention : un audit log ne démontre pas nécessairement, à lui seul, qu'un fichier CSV a quitté l'environnement. Il faut croiser les événements disponibles avec les journaux d'exécution et les preuves de stockage ou de téléchargement.

**Action ACT-08 :** archivage des audit logs et remplacement du flux CSV par Delta Sharing.

### ANO-04 — Ownership individuel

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

