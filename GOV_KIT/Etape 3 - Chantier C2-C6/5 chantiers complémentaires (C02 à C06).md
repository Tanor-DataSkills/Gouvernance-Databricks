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

<img width="1397" height="609" alt="image" src="https://github.com/user-attachments/assets/a424933e-57b2-412f-b9b4-ee3f90a40225" />

## Enchaînement recommandé dès la clôture de C01

### 1- Lancer C02 en premier (S2) : 

Aligner les schémas DEV/UAT/PROD et convertir dossiers_homologation_ue en Delta avant d'appliquer les politiques ABAC et la rétention.

### 2- Enchaîner avec C03 (S3) :

S'appuyer sur le socle prod_governance.abac et la classification validée en C01 pour déployer tags, masques et filtres de lignes.

### 3- Finaliser avec C04, C05 et C06 (S4–S5) : 

Verrouiller la conformité réglementaire (IATF 15 ans / purge RGPD) et industrialiser le contrôle continu ainsi que le partage externe.
