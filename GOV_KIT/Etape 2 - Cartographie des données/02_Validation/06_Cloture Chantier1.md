# Finaliser le chantier C01

Jusqu'ici nous avons obtenu notre premier livrable que les Owners ont validé. On a organisé une première réunion de présentation des résultats d'audit pour présentation et validation. il faut utiliser une requête SQL pour enregistrer l'information de validation dans la table ref_owner puis produire une preuve de validation(xlxs).
Pour clôturer le chantier 1, il faut traiter les 2 premières anomalies P0(Critiques à traiter rapidement) qui n'impacte pas la production:

- **Appliquez ACT-01** (Révoquer SELECT à account users sur prod_manufacturing.bronze_mes) pour corriger l'anomalie **ANO 1** (Privilège SELECT accordé à 'account users' sur le schéma bronze_mes exposant les matricules et noms des opérateurs à toute l'entreprise)
  
- **Appliquez ACT-02**(Retirer le binding READ_ONLY de prod_manufacturing vers ws-auto-uat) pour corriger l'anomalie **ANO 2** (Le workspace de recette (ws-auto-uat) possède un binding READ_ONLY vers prod_manufacturing, permettant la lecture de données PII de production en recette).

Voici la feuille de route opérationnelle pour finaliser le chantier C01 (exécution des actions P0 : ACT-01, ACT-02 et enregistrement formel de la validation des Data Owners : ACT-04), avec preuves horodatées et requêtes SQL prêtes à l'emploi.

## 1. Vue d'ensemble des jalons de clôture C01

<img width="1666" height="219" alt="image" src="https://github.com/user-attachments/assets/e228930b-7a17-4c97-9264-ccd86426accc" />


## 2. Exécution des actions P0 (ACT-01 et ACT-02)

### Étape A — Révocation ACT-01 (ANO-01)

Exécutez depuis ws-auto-prod (France Central) avec un compte disposant des droits d'administration sur le catalogue :
>
    -- 1. Constat avant révocation (à exporter en CSV avec query_id)
    SHOW GRANTS ON SCHEMA prod_manufacturing.bronze_mes;

    -- 2. Révocation immédiate de l'accès ouvert
    REVOKE SELECT ON SCHEMA prod_manufacturing.bronze_mes FROM `account users`;

    -- 3. Vérification de l'accès résiduel du groupe cible (à adapter si besoin)
    GRANT USE SCHEMA, SELECT ON SCHEMA prod_manufacturing.bronze_mes TO `GRP_DBX_DATA_ENGINEERS`;
    SHOW GRANTS ON SCHEMA prod_manufacturing.bronze_mes;
>

### Étape B — Retrait du binding ACT-02 (ANO-02)

1. Dans Account Console / Catalog Explorer (uc-metastore-france-central), ouvrir prod_manufacturing → onglet Workspaces (bindings).

2. Retirer le binding READ_ONLY vers ws-auto-uat (identifiant 1002002 dans votre référentiel de workspaces), en conservant ws-auto-prod.

3. Vérifier que les tests/recettes pointent vers uat_manufacturing (jeu anonymisé/synthétique).

4. Contrôler côté SQL :


>
      SELECT b.catalog_name,
          b.workspace_id,
          b.binding_type,
          rw.workspace_name,
          rw.environment
    FROM system.information_schema.catalog_workspace_bindings b
    LEFT JOIN prod_governance.registry.ref_workspaces rw
      ON b.workspace_id = rw.workspace_id
    WHERE b.catalog_name = 'prod_manufacturing'
    ORDER BY b.workspace_id;
 >

## 3. Mise à jour des registres après correction des ANO critiques(P0) & preuves horodatées

Après que nous ayons fait les tests de contrôle sur les effets des actions ACT 01 & ACT 02, nous devons mettre à jour les tables registry.ref_plan_actions et ref_anomalies_registre mais les status des anomalies doivent être en EN_VERIFICATION', le temps que les effets de présenter les nouveaux changements aux owners pour qu'ils confirment (valident) les effets des actions ACT 01 & ACT 02.

- Archive post_p0_<YYYYMMDDTHHMMSSZ> : enregistrer les sorties CSV des requêtes de contrôle (SHOW GRANTS et catalog_workspace_bindings), les captures UI (bindings après retrait) et un manifeste SHA-256 référençant les query_id.

- Mise à jour SQL (sans réexécuter 00_socle.sql en écrasement) :

>
      UPDATE prod_governance.registry.ref_plan_actions
     SET status     = 'TERMINE',
         updated_by = current_user(),
         updated_at = current_timestamp()
     WHERE action_id IN ('ACT-01', 'ACT-02');

     UPDATE prod_governance.registry.ref_anomalies_registre
     SET status        = 'EN_VERIFICATION',
         analyst_notes = CONCAT(COALESCE(analyst_notes, ''), ' | P0 appliqué (preuve post_p0 archivée).'),
         updated_by    = current_user(),
         updated_at    = current_timestamp()
     WHERE anomaly_id IN ('ANO-01', 'ANO-02');
>

## 4. Validation des Data Owners (ACT-04) dans ref_data_owners

Après avoir appliqué les actions ACT 01 & ACT 02 nous devons mettre à jour notre fichier Excel qui aura de nouvelles valeurs qui devront être présenté aux owners pour validation des resultats après application des actionsS'ils confirment que les applications des actions que nous avions fait(validation) sont effectives alors on enregistre les validation.

### 1. Présentation :

Projeter l'onglet 00_Comite_Direction de L01_Data_Asset_Inventory_Gouvernance_UC_Auto_v4.xlsx (synthèse par domaine, urgences P0/P1, graphiques) et envoyer le compte-rendu sous 24 h avec demande de confirmation écrite (« Bon pour accord » ou réserves).

<img width="1416" height="554" alt="image" src="https://github.com/user-attachments/assets/ddea48a6-854b-44d1-a414-a281646325d4" />

### 2.Demande de validation formalisée

Dès la sortie de reunion il faut envoyer des comptes rendu de reunion pour formaliser ACT-04, décliné par périmètre (OWN-01 à OWN-04) afin d'obtenir une validation écrite exploitable en audit (RGPD / IATF 16949).

**1. Compte-rendu exécutif (à joindre ou copier en tête de mail)**

Objet : [Gouvernance UC – C01] Compte-rendu comité L01 & demande de validation écrite (ACT-04) – 29/12/2026

Bonjour à tous,

Suite à notre point de gouvernance Unity Catalog (uc-metastore-france-central), le socle technique (prod_governance) est déployé sans impact sur les flux de production. Les actions critiques P0 (ACT-01 : révocation de SELECT à account users sur prod_manufacturing.bronze_mes ; ACT-02 : retrait du binding READ_ONLY de prod_manufacturing vers ws-auto-uat) sont engagées avec archivage des preuves horodatées (post_p0_<TIMESTAMP>).

Merci de bien vouloir nous retourner votre confirmation écrite (« Bon pour accord » ou réserves précises) avant le 06/01/2027 sur les points de votre périmètre. À réception, les statuts seront mis à jour dans prod_governance.registry.ref_data_owners (avec validation_date = 2026-12-29 ou date de retour) et dans le classeur L01_Data_Asset_Inventory_Gouvernance_UC_Auto_v4.xlsx (onglet 00_Comite_Direction).

**2. Courriels ciblés par périmètre (OWN-01 à OWN-04)**

**A. OWN-01 — M. Laurent Moreau (Directeur Industriel)**

Périmètre : prod_manufacturing (catalogue global — Production & Usines : Bron, Douai, Valenciennes ; RGPD / IATF 16949)

Points à valider :

Confirmation de votre rôle de Data Owner sur prod_manufacturing (hors exception silver_qualite rattachée à OWN-02).

Validation de la criticité des actifs industriels (dont raw_operator_badges et fact_oee_journalier) et du suivi ACT-01 / ACT-02.

Accord sur la priorité P1 de transfert d'ownership (ANO-04) et la complétude des descriptions (ANO-05), puis P2 sur le cloisonnement multi-usines (ANO-06).

**B. OWN-03 — Mme Claire Lefèvre (Directrice Supply Chain)**

Périmètre : prod_supply_chain (catalogue global — Supply Chain & Logistique ; RGPD / IATF 16949)

Points à valider :

Confirmation de votre rôle de Data Owner sur prod_supply_chain.

Validation de l'inventaire des schémas/volumes et du classement des données fournisseurs (dont contacts/coordonnées sensibles).

Accord sur les actions P1 (ACT-03 / ACT-04 : ownership, documentation, parité DEV/UAT/PROD sur ANO-07).

**C. OWN-02 & OWN-04 — M. Henri Delacroix (Directeur Qualité & R&D)**

Périmètre : prod_manufacturing.silver_qualite (OWN-02) et prod_rd_qualite (OWN-04) — Contrôle Qualité, R&D, Homologation & Traçabilité Sécurité (IATF_16949_15Y / RGPD)

Points à valider :

Confirmation de votre double rattachement (OWN-02 sur silver_qualite et OWN-04 sur prod_rd_qualite).

Validation de la criticité des jeux de traçabilité pièces/VIN et des éventuelles réserves (ex. calendrier de conversion Delta / rétention 15 ans sur dossiers_homologation_ue — ANO-08 / ACT-07).

Accord sur le remplacement de l'export manuel nb-884 (ANO-03 / ACT-08) par un partage sécurisé (prod_governance.sharing).

### 3.Enregistrement des validations dès réception des retours écrits :
Une fois que que les owners valident les chiffres alors il faut utiliser les requêtes SQL pour enregistrer les validations il faut nécessairement une réponse écrite des owners.
les valeurs des tables ref_data_owners, ref_plan_actions et ref_anomalie peuvent etre changér
>
    -- Exemples à adapter selon les retours effectifs du comité C01
    UPDATE prod_governance.registry.ref_data_owners
    SET validation_status = 'VALIDE',
        validation_date   = DATE '2026-12-29',
        updated_by        = current_user(),
        updated_at        = current_timestamp()
    WHERE owner_rule_id = 'OWN-01'; -- M. Laurent Moreau (prod_manufacturing)

    UPDATE prod_governance.registry.ref_data_owners
    SET validation_status = 'VALIDE',
        validation_date   = DATE '2026-12-29',
        updated_by        = current_user(),
        updated_at        = current_timestamp()
    WHERE owner_rule_id = 'OWN-03'; -- Mme Claire Lefèvre (prod_supply_chain)

    UPDATE prod_governance.registry.ref_data_owners
    SET validation_status = 'VALIDE_AVEC_RESERVES',
        validation_date   = DATE '2026-12-29',
        updated_by        = current_user(),
        updated_at        = current_timestamp()
    WHERE owner_rule_id IN ('OWN-02', 'OWN-04'); -- M. Henri Delacroix (silver_qualite & prod_rd_qualite)

    UPDATE prod_governance.registry.ref_plan_actions
    SET status     = 'TERMINE',
        updated_by = current_user(),
        updated_at = current_timestamp()
    WHERE action_id = 'ACT-04';
>

## 5. Critères de clôture formelle du chantier C01

- Zéro privilège SELECT résiduel sur prod_manufacturing.bronze_mes pour account users.

- Zéro binding actif de prod_manufacturing vers ws-auto-uat (hors prod_governance si prévu).

- 100 % des règles OWN-01 à OWN-05 renseignées avec validation_status et validation_date, et preuves d'accord archivées.

- Vérification finale via

  SELECT * FROM prod_governance.registry.v_synthese_domaine_c01; et

  SELECT * FROM prod_governance.registry.v_anomalies_et_actions_c01;,

  puis mise à jour du statut des colonnes de validation dans L01_Data_Asset_Inventory_Gouvernance_UC_Auto_v4.xlsx.
