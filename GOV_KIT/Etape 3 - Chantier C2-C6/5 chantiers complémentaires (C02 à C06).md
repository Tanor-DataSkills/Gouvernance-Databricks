# 5 chantiers complémentaires (C02 à C06)

Une fois le chantier C01 clôturé (socle prod_governance déployé, actions P0 levées et validations Data Owners actées), la suite de la feuille de route s'articule autour de 5 chantiers complémentaires (C02 à C06), 
directement alignés sur votre plan d'actions (ACT-05 à ACT-08).

Nous rappelons que la fermeture du chantier C01 est acté si les conditions suivantes sont respectées:

- Zéro privilège SELECT résiduel sur prod_manufacturing.bronze_mes pour account users.

- Zéro binding actif de prod_manufacturing vers ws-auto-uat (hors prod_governance si prévu).

- 100 % des règles OWN-01 à OWN-05 renseignées avec validation_status et validation_date, et preuves d'accord archivées.

- Vérification finale via

SELECT * FROM prod_governance.registry.v_synthese_domaine_c01; et

SELECT * FROM prod_governance.registry.v_anomalies_et_actions_c01;,

puis mise à jour du statut des colonnes de validation dans L01_Data_Asset_Inventory_Gouvernance_UC_Auto_v4.xlsx.

Ci-dessous le résumé des chantiers C02 à C06

<img width="1405" height="580" alt="image" src="https://github.com/user-attachments/assets/325cc521-2bc0-45b9-924b-86c1a411b588" />

---

Voici une démarche de bout en bout pour chaque chantier, structurée en phases : cadrage, conception, mise en œuvre, tests, industrialisation, puis clôture. La logique commune est de produire à chaque fois des preuves vérifiables : inventaire, code versionné, tests de recette, procédure d’exploitation et PV de clôture.

## C02 — DDL, parité DEV / UAT / PROD et qualité technique

### Problème à résorber (ACT-05 / ANO-07, ANO-08) : 

Les DDL ne sont pas versionnés de façon fiable, les environnements peuvent diverger et des tables legacy au format PARQUET subsistent hors du standard Delta Managed. L’objectif est de rendre la promotion reproductible, testable et auditables, puis de supprimer les formats legacy.

### Objectif opérationnel : 

Faire de prod_governance.registry la source de vérité des DDL, promouvoir les changements par DABs et éliminer progressivement les tables PARQUET legacy au profit de tables Delta managées.

### 1- Cadrer et inventorier

Recenser toutes les tables des trois environnements, leur format, leur propriétaire, leur fréquence de changement et leurs dépendances ; identifier les tables PARQUET, les DDL non versionnés et les écarts DEV/UAT/PROD.

### 2- Concevoir le registre

Définir le schéma de prod_governance.registry : nom complet de la table, environnement, version, hash du DDL, auteur, date, ticket, statut, propriétaire et commentaire de migration.

### 3- Versionner les DDL

Extraire les DDL de référence, les stocker dans Git et les publier dans le registre via un job automatisé à chaque merge ou déploiement. Le registre doit être alimenté par le pipeline, jamais saisi manuellement.

### 4- Traiter les formats legacy

Pour chaque table PARQUET, choisir entre conversion en Delta, recréation en table managée ou archivage. Valider le schéma, le nombre de lignes, les contrôles de nullité et les checksums avant bascule.

### 5- Industrialiser avec DABs

Créer un bundle par domaine ou par équipe, avec des cibles dev, uat et prod, des variables par environnement et des Service Principals distincts pour le déploiement et l’exécution. Le pipeline doit exécuter databricks bundle validate, un déploiement en UAT, les tests, puis une promotion en PROD avec approbation.

### 6- Mettre en place la parité

Automatiser une comparaison de schéma, de types, de contraintes, de partitions et de propriétés entre environnements. Un écart bloquant doit faire échouer le pipeline.

### 7- Organiser la bascule

Geler les changements manuels, déployer en UAT, effectuer une recette métier et technique, puis promouvoir en PROD avec fenêtre de rollback documentée.

### 8- Clôturer

Livrer le registre peuplé, le bundle CI/CD, le rapport de parité, la liste des tables migrées et le runbook de rollback. Le chantier est clos lorsque 100% des tables critiques sont versionnées, que la promotion DEV → UAT → PROD est automatisée et qu’aucune table PARQUET critique ne subsiste.

## C03 — Tags Unity Catalog, masquage PII et Row Filtering

### Objectif opérationnel : 

Appliquer une politique ABAC centralisée plutôt que des grants table par table.

### 1- Classifier les données

Inventorier les colonnes sensibles et définir la taxonomie des tags : pii_type avec les valeurs matricule, email, iban, vin, site_usine avec Bron, Douai, Valenciennes, et criticality avec high, medium, low.

### 2- Créer les tags gouvernés

Déclarer les tags au niveau du catalogue ou du metastore, définir les propriétaires et les droits d’application. Les politiques ABAC s’appuient sur des tags gouvernés, pas sur des tags libres.

### 3- Appliquer les tags

Les appliquer aux colonnes et aux tables via SQL ou API, avec héritage au niveau schéma/catalogue lorsque pertinent. Faire valider la classification par les data stewards métier.

### 4- Développer les fonctions de masquage

Créer dans prod_governance.abac les UDF de masquage pour matricule, email, IBAN et VIN. Prévoir un comportement différencié pour les groupes habilités, les auditeurs et les utilisateurs standards.

### 5- Développer les row filters

Créer une UDF de filtrage par site, avec une table de correspondance utilisateur/site ou des groupes Unity Catalog. Éviter de coder les règles en dur dans chaque table.

### 6- Créer les politiques ABAC

Définir des politiques ROW FILTER et COLUMN MASK au niveau catalogue ou schéma, conditionnées par les tags, avec des exemptions explicites pour la sécurité, l’audit et les comptes de service. Vérifier les prérequis de calcul : Serverless ou Runtime 16.4+ avec filtrage fine-grained activé.

### 7- Tester par personas

Tester avec un utilisateur Bron, un utilisateur Douai, un utilisateur central, un auditeur, un Service Principal et un compte externe. Vérifier le masquage, le filtrage, les exemptions et l’impact sur les performances.

### 8- Clôturer

Livrer le référentiel de tags, les UDF, les politiques, la matrice de tests et le runbook d’ajout d’une nouvelle colonne PII. Le chantier est clos lorsque les colonnes PII critiques sont taguées, que les politiques sont actives en PROD et que les tests par persona sont validés.

## C04 — Rétention légale IATF 16949 et purge RGPD

### Objectif opérationnel :

Garantir une conservation de 15 ans pour les données qualité, tout en supprimant proprement les données opérateurs devenues inutiles.

### 1- Cadrer les obligations

Cartographier les données de prod_rd_qualite concernées par IATF 16949, les durées légales, les données à conserver et les données personnelles soumises à purge. Faire valider la matrice par le juridique, le DPO et le responsable qualité.

### 2- Définir la politique de rétention

Pour chaque table, préciser la durée de conservation, les exceptions de legal hold, la procédure de restitution et les responsables. La rétention légale ne doit pas reposer uniquement sur l’historique Delta.

### 3- Protéger contre les suppressions accidentelles

Restreindre les droits DELETE, DROP et VACUUM, retirer ces privilèges aux utilisateurs standards, imposer des tables managées et documenter la procédure de restauration. Pour les données critiques, prévoir un deep clone ou une copie archivée vers un stockage immuable avec cycle de vie de 15 ans.

### 4- Configurer la rétention Delta

Ajuster les propriétés de table et la politique de VACUUM pour ne jamais supprimer les fichiers nécessaires à la restauration. Le seuil par défaut de VACUUM est de 7 jours, et il faut le maintenir à au moins 7 jours.

### 5- Automatiser la purge RGPD

Pour raw_operator_badges, identifier les enregistrements éligibles, appliquer une suppression ou une anonymisation selon la base légale, journaliser chaque lot et conserver la preuve de purge. Enchaîner avec un VACUUM contrôlé pour supprimer physiquement les fichiers expirés.

### 6- Tester les scénarios

Tester la restauration d’une table supprimée, la conservation d’un enregistrement sous legal hold, la purge d’un opérateur et l’absence de résidus dans les fichiers après rétention.

### 7- Clôturer

Livrer la matrice de rétention, les propriétés de table, les jobs de purge, les preuves de tests et le runbook d’incident. Le chantier est clos lorsque la conservation 15 ans est démontrée sur un échantillon, que la purge RGPD est automatisée et que le DPO a validé les preuves.

## C05 — Audit Logs, surveillance et alerting continu

### Objectif opérationnel : 

Disposer d’une archive durable des logs et d’une capacité de détection des dérives de gouvernance.

### 1- Définir le périmètre

Lister les événements à surveiller : accès ouverts, grants excessifs, run_as humain, exports hors Unity Catalog, création de shares, accès aux données PII, suppressions et changements de propriétaires.

### 2- Configurer la livraison

Activer la livraison des logs d’audit au niveau du compte vers un stockage cloud dédié, avec chiffrement, contrôle d’accès et politique de cycle de vie. Les logs Databricks sont conservés au moins un an par la plateforme, mais l’archive de conformité doit être conservée dans votre stockage.

### 3- Construire l’entrepôt d’audit

Ingérer les fichiers JSON dans prod_governance.audit avec Auto Loader, puis normaliser dans une table silver : horodatage, utilisateur, action, ressource, résultat, adresse IP, workspace et environnement.

### 4- Créer les détections

Développer des requêtes de détection pour les accès ouverts, les GRANT à users ou account users, les run_as humains, les exports CSV/Excel hors UC et les accès inhabituels aux colonnes PII.

### 5- Mettre en place les alertes

Brancher les détections sur des alertes Databricks, un webhook SIEM ou un canal d’astreinte, avec une severity, un propriétaire et un délai de prise en charge.

### 6- Tester et ajuster

Réaliser un exercice de simulation : création volontaire d’un accès ouvert, export hors UC et run_as humain. Vérifier que l’alerte arrive, que le runbook est applicable et que le faux positif est gérable.

### 7-Clôturer

Livrer l’archive, les tables d’audit, le catalogue de détections, les alertes et les runbooks. Le chantier est clos lorsque les logs sont livrés sans interruption, que les trois familles de dérives sont détectées automatiquement et qu’un exercice de bout en bout a été validé.

## C06 — Partage sécurisé et Delta Sharing

### Objectif opérationnel : 

Supprimer les exports manuels hors Unity Catalog, notamment le notebook nb-884 sur les VIN et pièces de sécurité, au profit de vues gouvernées et de Delta Sharing.

Inventorier les exports. Recenser les notebooks, jobs et fichiers CSV SharePoint qui contournent UC, identifier les consommateurs, les colonnes exportées et la fréquence.

### 1- Concevoir les vues gouvernées

Créer dans prod_governance.sharing des vues qui exposent uniquement les colonnes nécessaires, avec filtrage par site et masquage des données sensibles. Les vues doivent s’appuyer sur les politiques ABAC du chantier C03.

### 2- Configurer Delta Sharing

Créer le share, les recipients et les grants sur les vues uniquement, jamais sur les tables brutes. Les vues partageables doivent être définies sur des tables Delta ou d’autres vues partageables.

### 3- Sécuriser l’accès

Mettre en place une rotation des tokens, une liste d’IP autorisées si disponible, une journalisation des accès et une procédure de révocation immédiate.

### 4- Migrer les consommateurs

Accompagner les équipes dans le remplacement du CSV SharePoint par une requête sur la vue partagée, tester les droits côté recipient et vérifier les volumes et les colonnes.

### 5- Décommissionner l’existant

Supprimer le notebook nb-884, les exports planifiés, les liens SharePoint et les identifiants associés. Conserver une période de double-run courte pour comparer les résultats.

### 6- Clôturer

Livrer les vues, le share, la liste des recipients, les tests de non-régression et la preuve de décommissionnement. Le chantier est clos lorsque plus aucun export manuel de VIN ou de pièces de sécurité n’est produit, que les consommateurs passent par Delta Sharing et que les accès sont audités.

## Séquencement recommandé

Je recommande de démarrer C02 et C03 en parallèle, car C02 fournit les fondations de déploiement et C03 les règles de classification. C04 peut démarrer après la stabilisation des tables, C05 après C03 pour disposer des tags et des politiques à surveiller, et C06 après C03 pour réutiliser les vues et les masques. La clôture de chaque chantier doit être prononcée sur la base d’un dossier de preuves : inventaire, code, tests, captures, PV de recette et runbook d’exploitation.





## Enchaînement recommandé dès la clôture de C01

### 1- Lancer C02 en premier (S2) : 

Aligner les schémas DEV/UAT/PROD et convertir dossiers_homologation_ue en Delta avant d'appliquer les politiques ABAC et la rétention.

### 2- Enchaîner avec C03 (S3) :

S'appuyer sur le socle prod_governance.abac et la classification validée en C01 pour déployer tags, masques et filtres de lignes.

### 3- Finaliser avec C04, C05 et C06 (S4–S5) : 

Verrouiller la conformité réglementaire (IATF 15 ans / purge RGPD) et industrialiser le contrôle continu ainsi que le partage externe.
