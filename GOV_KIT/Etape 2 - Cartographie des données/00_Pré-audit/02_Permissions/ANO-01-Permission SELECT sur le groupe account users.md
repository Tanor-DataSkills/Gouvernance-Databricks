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

> [!IMPORTANT]
> 
> # Conclusion :

**A la phase de pré-audit nous avons constaté Privilège SELECT accordé à 'account users' sur le schéma bronze_mes exposant les matricules et noms des opérateurs à toute l'entreprise:**

- **prod_manufacturing.bronze_mes.raw_operator_badges**.


Ces informations de pré-audit doivent être renseigné manuellement dans l'onglet 09_Registre_Anomalies et présenté aux métiers pour validation.
Si l'anomalie ANO-01 — Permission SELECT sur le groupe account users est confirmé, Il faut enregistrer l'information dans ref_anomalies_registre en renseignant simplement anomaly_id, detection_key, impacted_asset, action_owner et status — les champs par défaut (catégorie, sévérité, risque, action type, modèle SQL) remontent automatiquement depuis ref_catalogue_anomalies. Après exécution des requêtes on génère le fichier Excel.

**Risques réglementaires :** Violation directe RGPD (Art. 5 & 32 - confidentialité des données RH/opérateurs).

**Action corrective:** Révoquer immédiatement le privilège SELECT accordé à `account users` sur `prod_manufacturing.bronze_mes` et restreindre l'accès au seul groupe `GRP_DBX_DATA_ENGINEERS`.

**Action ACT-01 :** révocation de la permission trop large et attribution aux groupes autorisés.

Attention : vérifier les héritages de permissions et les autres grants avant toute révocation.

Exemple de correction à envisager, après validation des impacts par les responsables de données :
>
    REVOKE SELECT
    ON SCHEMA prod_manufacturing.bronze_mes
    FROM `account users`;
>

Cette commande est illustrative : si le droit provient du catalogue, il faut corriger l'attribution au niveau du catalogue. Si le droit est attribué directement aux tables, ces attributions doivent également être traitées.
