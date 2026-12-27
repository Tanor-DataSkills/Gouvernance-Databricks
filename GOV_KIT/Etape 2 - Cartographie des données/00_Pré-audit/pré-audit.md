
# Pré-audit Databricks Unity Catalog – Gouvernance C01

## État des lieux avant exécution de 00_socle.sql

### Objectif

L'objectif est de réaliser un pré-audit technique et organisationnel de l'existant, avant tout déploiement du socle de gouvernance, afin de :

1- Identifier les objets Databricks déjà existants et éviter les conflits avec les futurs objets.

2- Contrôler les permissions, les propriétaires, les bindings des workspaces et les expositions de données.

3- Détecter les écarts de gouvernance correspondant aux anomalies ANO-01 à ANO-08 prévues dans 00_socle.sql.

4- Identifier les anomalies supplémentaires non prévues dans le script.

5- Constituer un premier registre ref_anomalies_registre, avec des preuves vérifiables et des actions de remédiation.

6- Préparer l'exécution du socle sans modifier prématurément les droits ou les données existantes.

7- Lors d'une nouvelle anomalie : il suffit d'insérer une ligne dans ref_anomalies_registre en renseignant simplement anomaly_id, detection_key, impacted_asset, action_owner et status — les champs par défaut (catégorie, sévérité, risque, action type, modèle SQL) remontent automatiquement depuis ref_catalogue_anomalies.

Principe essentiel : le pré-audit doit être réalisé en lecture seule. On ne crée pas encore le catalogue prod_governance, on ne modifie aucun droit et on ne corrige aucune anomalie pendant cette phase.

Il faut distinguer trois types de constats :

- Anomalie confirmée : preuve technique suffisante.

- Anomalie suspectée : indice nécessitant une validation complémentaire.

- Contrôle non réalisable : manque de privilèges, de visibilité ou de données d'audit.

Il est important de ne pas inscrire automatiquement les huit anomalies de démonstration du script comme des anomalies réelles. Elles doivent être vérifiées dans l'environnement cible.


## 1. Périmètre du pré-audit

Le script 00_socle.sql couvre plusieurs dimensions de gouvernance. Je recommande de structurer le pré-audit entre 8 à 10 axes.

<img width="918" height="465" alt="image" src="https://github.com/user-attachments/assets/a1ae293d-e4ed-49a6-8a2b-5db1bce5d661" />

> [!NOTE]
> Résultat attendu

Un dossier de pré-audit contenant :

1- Les extractions SQL brutes

2- Les captures d'écran des configurations Databricks

3- Les résultats des contrôles

4- Le registre initial des anomalies(utiliser l'onglet 09_Registre_Anomalies de notre fichier excel(pré-rempli à la main en pré-audit)

5- Le plan d'actions proposé(utiliser l'onglet 10_Plan_Recommandations de notre fichier excel(pré-rempli à la main en pré-audit)

6- La liste des points restant à valider avec les métiers et les administrateurs


## 2. Préparer l'environnement et les preuves

### 2.1 Identifier les environnements

Avant de commencer, identifier les workspaces et leur correspondance avec les environnements.

Dans votre script, les valeurs suivantes sont des exemples à confirmer :


<img width="811" height="167" alt="image" src="https://github.com/user-attachments/assets/0a8dba97-274f-47e3-8ab1-25244fd7a223" />



Ne pas considérer ces identifiants comme des valeurs réelles tant qu'ils n'ont pas été vérifiés dans l'Account Console.

### 2.2 Vérifier & préparer l'environnement de diagnostic (les prérequis techniques)

Il faut des Contrôles préalables avant toute requête :

- Unity Catalog : Vérifier que le compte dispose des privilèges de consultation nécessaires.

- Account Console : Identifier le metastore Unity Catalog associé aux workspaces.

- Unity Catalog : Vérifier la disponibilité des catalogues prod_manufacturing, prod_rd_qualite et prod_governance.

- System Tables : Vérifier que les tables système nécessaires sont activées et accessibles.

- Jobs & Workflows : vérifier les identités d'exécution.

- Storage : vérifier les emplacements externes et les formats de stockage.

  Les System Tables à privilégier sont :

<img width="893" height="274" alt="image" src="https://github.com/user-attachments/assets/07750c66-511f-4721-931a-93c5f5edf4a6" />

La disponibilité exacte des tables dépend des fonctionnalités activées, de la région et des droits accordés.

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


### 2.3 Convention de conservation des preuves

Je recommande de créer un dossier de preuves avec cette organisation :

<img width="566" height="827" alt="image" src="https://github.com/user-attachments/assets/c47aa73c-e0d5-4732-ae69-ca9345737402" />

----------------------------------------------------------------------------------------------------------------------------------------------

### Autre méthode de conservation de preuves (dossier de pré-audit C01)

Conservez ces éléments horodatés avant de lancer `00_socle.sql` (puis après exécution pour justifier la piste d'audit et la remédiation) :

**Exports des résultats SQL** : sauvegarder en CSV/Parquet ou dans un dossier d'archive daté (`YYYY-MM-DD`) les sorties des 4 requêtes ci-dessus, avec l'identifiant de requête (`query_id`) ou le timestamp d'exécution.

**Captures Account Console / Workspace UI** :

- Liste des workspaces et leurs IDs (`DEV`, `UAT`, `PROD`) + région du metastore.
- Écran des **Workspace Bindings** sur les catalogues `prod_*` (preuve d'un éventuel binding vers `UAT`/`DEV`).
- Configuration **Run as** des jobs critiques en production (preuve d'un `run_as_user_name` nominatif le cas échéant).
  
**Fiche de traçabilité d'initialisation** : noter pour chaque ligne insérée dans `ref_anomalies_registre` et `ref_plan_actions`:
  * le `detection_key` retenu (aligné sur `ref_catalogue_anomalies`),
  * la source de preuve exacte (nom de la requête/vue système ou capture d'écran),
  * la priorité (`P0`, `P1`, `P2`, `P3`), le responsable (`action_owner`) et l'échéance cible (`target_due_date`).


-------------------------------------------------------------------------------------------------------------------------------------------------


# Conclusion

La phase de pré-audit est la première chose à faire dans un projet de gouvernance Databricks afin d'avoir une cartographie initial de l'environnement. Ce pré-audit doit être prouvé par des document de preuve et présenté aux autres équipes pour obtenir leur validation du diagnostique et des actions de correction proposées.

Après collecte des preuves du pré-audit on rempli les onglets 09_Registre_Anomalies et 10_Plan_Recommandations de notre fichier SQL puis organiser un point de validation de ces anomalies et proposition d'actions.



## Fiche_initial_registre_anomalie_2026-12-27 00:00:00

Après la phase de pré-audit les conclusions sont enregistrées dans le fichier horodaté **Fiche_initial_registre_anomalie_2026-12-27 00:00:00**


<img width="1889" height="534" alt="image" src="https://github.com/user-attachments/assets/a0024a6a-d905-4a20-9a2e-7d6008dd827c" />


## Plan d'action

<img width="1858" height="303" alt="image" src="https://github.com/user-attachments/assets/d12dd4a4-6dd8-4629-bdfd-f27b6e2fa92f" />



## A faire tout juste après pré-audit

Tout juste après le pré-audit (une fois le dossier horodaté archivé et le manifeste généré), l'enchaînement consiste à poser le socle de gouvernance de manière idempotente, à injecter les constats initiaux sans écraser les futures saisies humaines, puis à déclencher les remédiations critiques P0 avant le comité de validation.

### 1. Séquence d'exécution immédiate (post-pré-audit)

**1-Figer et vérifier le dossier de pré-audit :**

Contrôler la présence des  exports CSV ou Excel (A à D), des captures UI, de la fiche de traçabilité et des empreintes SHA-256 dans le manifeste (référence de comparaison pour le post-remédiation).

**2- Exécuter 00_socle.sql (v3) :**

Créer le catalogue prod_governance, les 5 schémas (registry, abac, audit, lineage, sharing), les droits de base et les 4 tables de référentiel humain (ref_workspaces, ref_data_owners, ref_anomalies_registre, ref_plan_actions), alimentées via MERGE INTO ... WHEN NOT MATCHED THEN INSERT.

**3- Exécuter 01_ref_catalogue_anomalies.sql :**

Charger le référentiel des 25 clés detection_key afin de disposer des libellés, sévérités par défaut et modèles SQL avant les jointures.

**4- Compléter ref_anomalies_registre et ref_plan_actions avec les écarts du pré-audit :**
Ajouter uniquement les anomalies nouvelles constatées dans les exports A–D (en conservant la clé detection_key et la référence du fichier/ID de requête de preuve), sans faire de INSERT OVERWRITE.

**5- Exécuter les actions P0 immédiates (ACT-01 et ACT-02) :**

révoquer les accès ouverts (account users) sur les périmètres sensibles identifiés (ex. prod_manufacturing.bronze_mes),

retirer les bindings non conformes (prod_* vers ws-auto-uat / ws-auto-dev).

**6- Lancer l'extraction technique complète (01_inventaire_patrimoine_c01.sql et 02_lineage_permissions_parite_c01.sql) :**

Consolider L01_asset_inventory, le lignage/jobs, les privilèges effectifs et la parité DEV / UAT / PROD avec LEFT JOIN vers les référentiels.

**7- Déployer 04_vues_export_c01.sql (v3) et rafraîchir le classeur Excel (v3) :**

Vérifier v_synthese_domaine_c01, v_anomalies_et_actions_c01 et v_impact_tables_critiques.
