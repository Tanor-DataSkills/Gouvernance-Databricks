# Validation de la cartographie

Après la phase de Post-pré-audit nous obtenons notre premier livrable qui cartographie l'ensemble de l'environnement Databricks.Pour présenter efficacement votre premier livrable (L01 – Cartographie du patrimoine, registre d'anomalies et plan d'actions C01) aux Data Owners métiers (M. Laurent Moreau, Mme Claire Lefèvre, M. Henri Delacroix) sans les noyer dans la technique SQL, l'objectif est d'adopter une approche orientée risques métier, conformité (RGPD / IATF 16949) et décisions.
Chaque Data owner doit confirmer(valider) si la cartographie reflète réellement l'existant dans son métier. Sa décision repose sur l'onglet 01_Synthèse_Validation donnant pour chaque catalog:
- Le nombre de Schemas
- Le nombre de Tables/ Views
- Le nombre de Volume UC
- Le nombre de Tables critiques
- Le nombre d'anomalies détectés
- Le Data owner par métier(affilié par catalog)
- Le statut et date de validation
  
Voici un support de validation prêt à l'emploi pour animer le comité L01 – Data Asset Inventory (Chantier C01) avec les Data Owners métiers et enregistrer leurs décisions dans prod_governance.registry.ref_data_owners ainsi que dans l'onglet 01_Synthèse_Validation du classeur Excel.

# 1. Ordre du jour & Objectif du comité (30 à 45 min)

**Objectif :** valider l'exhaustivité du patrimoine de données identifié dans Unity Catalog (uc-metastore-france-central — France Central), confirmer les Data Owners métiers et périmètres réglementaires (RGPD, IATF 16949 / traçabilité 15 ans, secret industriel), et acter les anomalies ainsi que les actions prioritaires (P0 / P1).

# 2. Déroulé recommandé du Comité de Validation (45 à 60 min)

- **Introduction & Contexte (5 min) :**
  Rappeler l'objectif du chantier C01 (maîtriser le patrimoine, sécuriser RGPD & IATF 16949) et préciser que le socle prod_governance est déjà déployé sans aucun impact sur la production.

- **Revue des urgences P0 déjà identifiées / traitées (10 min) :**

  Présenter factuellement les risques critiques (ANO-01 accès ouvert sur bronze_mes, ANO-02 binding UAT vers PROD) et confirmer l'accord de révocation / retrait de binding (ACT-01, ACT-02).

- **Validation par domaine — Tour de table (25 min) :**  Passer en revue les 3 périmètres un par un pour valider trois points précis :

  1- Le nom du Data Owner métier (et de son relais Data Steward).

  2- La criticité / sensibilité des tables identifiées (PII, VIN, pièces de sécurité IATF).

  3- La priorité et l'échéance des actions P1 à P3 (ACT-03 à ACT-08).

- **Clôture & Prochaines étapes (5 min) :**
  Acter les décisions, préciser la date d'envoi du compte-rendu et annoncer le lancement du chantier suivant (C02 – parité DEV/UAT/PROD et DDL).

**Participants :**

- M. Laurent Moreau (Directeur Industriel — prod_manufacturing)

- Mme Claire Lefèvre (Directrice Supply Chain — prod_supply_chain)

- M. Henri Delacroix (Directeur Qualité & R&D — prod_rd_qualite et silver_qualite)

- Lead Gouvernance / Architecte Databricks / CDO (animation et mise à jour des référentiels) Tanor

# 3. Synthèse chiffrée à présenter par domaine

Le fichier de synthèse à présenter correspond aux onglet  **00_Comite_Direction** et **01_Synthèse_Validation**

<img width="1816" height="531" alt="image" src="https://github.com/user-attachments/assets/e60e8678-f2ee-4fa7-ab40-7848c3dd8a16" />

---

<img width="1801" height="203" alt="image" src="https://github.com/user-attachments/assets/f48e5b0c-5ec5-4545-be70-a37aeb0ec40e" />

# 4. Points de revue et décisions attendues par Data Owner
Pour chaque environnement il faut échanger avec le Data owner pour qu'il confirme et valide les constats(cartographie). La demande de validation se fait par email et l'enregistrement de cette validation se fait par sql.

## A. prod_manufacturing — M. Laurent Moreau (avec M. Henri Delacroix sur silver_qualite)

**Périmètre couvert :** bronze_mes (raw_plc_telemetry, raw_operator_badges, raw_machine_alarms), silver_qualite (ctrl_dimensionnel_pieces, non_conformites_ligne), gold_oee (fact_oee_journalier, v_oee_usine_bron).

**Points clés & écarts à valider :**

- Sécurité / RGPD (ANO-01) : raw_operator_badges contient les matricules et identités opérateurs (matricule_operateur, nom_prenom_operateur) et le schéma bronze_mes a un accès SELECT ouvert à account users (révocation immédiate P0 proposée).

- Isolation (ANO-02) : binding READ_ONLY de prod_manufacturing vers ws-auto-uat à retirer pour éviter l'exposition de données de production en recette.

- Ownership & documentation (ANO-04, ANO-05) : non_conformites_ligne a un propriétaire individuel (user.jean.dupont@auto-eti.fr / job-115) et raw_operator_badges n'a pas de description SQL ni de Data Owner déclaré.

- Cloisonnement usines (ANO-06) : fact_oee_journalier est consultable sans filtre de ligne par site (BRON, DOUAI, VALENCIENNES) en attendant le Row Filter ABAC (C03).

## B. prod_supply_chain — Mme Claire Lefèvre

**Périmètre couvert :** bronze_erp (raw_sap_purchase_orders, raw_supplier_contacts), silver_logistique (flux_lots_composants, etat_stocks_usines), gold_fournisseurs (dim_scorecard_fournisseurs).

**Points clés & écarts à valider :**

- Données PII / Finance (ANO-05) : raw_supplier_contacts expose des emails, téléphones et IBAN fournisseurs sans description SQL renseignée.

- Parité DEV / UAT / PROD (ANO-07) : raw_supplier_contacts est présente uniquement en PROD (absente en DEV et UAT).

## C. prod_rd_qualite — M. Henri Delacroix

**Périmètre couvert :** bronze_bancs_essai (raw_essais_endurance, raw_telemetry_vehicules_test), silver_homologation (rapports_essais_securite, dossiers_homologation_ue), gold_tracabilite_pieces (genealogie_pieces_securite, v_rappel_constructeur_oem).

**Points clés & écarts à valider :**

- RGPD + IATF 16949 (rétention 15 ans) : raw_telemetry_vehicules_test (VIN + GPS, sans description) et genealogie_pieces_securite / v_rappel_constructeur_oem (traçabilité pièce -> lot -> VIN sur 15 ans).

- Exfiltration hors UC (ANO-03) : export CSV ad-hoc (nb-884) depuis genealogie_pieces_securite vers SharePoint par un compte nominatif (à remplacer par Delta Sharing).

- Format legacy (ANO-08) : dossiers_homologation_ue est une table EXTERNAL au format PARQUET (conversion vers DELTA et règles de rétention 15 ans prévues en C02 / C04).


# 5. Formaliser et tracer les validations (piste d'audit)
Pour qu'une validation soit opposable lors d'un audit IATF 16949 ou RGPD, ne vous contentez pas d'un accord oral en réunion :

**1. Envoyer un courriel de confirmation sous 24 h** résumant les décisions par domaine, avec demande de réponse écrite (« Bon pour accord » ou réserves précises) sous 5 jours ouvrés.

**2. Mettre à jour vos tables de gouvernance dès réception des retours via des UPDATE ciblés** (sans réexécuter 00_socle.sql en écrasant l'existant) :
Modèle de courriel de restitution et demande de validation

**Exemple de mail**

Objet : [Gouvernance Data C01] Compte-rendu & validation de la cartographie – Périmètre [Domaine]

Bonjour,

Suite à notre comité de gouvernance Unity Catalog du [date], vous trouverez en pièce jointe la synthèse du livrable L01 pour votre périmètre ([ex. prod_manufacturing]).

Pour rappel, le socle technique (prod_governance) a été déployé sans impact sur les flux de production. Merci de bien vouloir me confirmer par retour de mail d'ici le [date + 5j] votre accord (ou vos éventuelles réserves) sur les 3 points suivants :

1. Responsabilité (Data Owner) : confirmation de votre rôle sur [catalogue / schéma].

2. Actifs critiques & conformité : validation de la classification des tables identifiées (RGPD / IATF 16949).

3. Plan d'actions : validation des priorités P0/P1 et des échéances associées (ACT-XX).

Dès réception de votre retour, votre validation sera enregistrée dans notre registre officiel de gouvernance (prod_governance.registry.ref_data_owners).

Cordialement,


**Exemple de requête SQL pour enregistrer la validation dans ref_data_owners après la réunion( Post_ Validation Updates.sql)**

Pour qu'une validation soit opposable lors d'un audit IATF 16949 ou RGPD, ne vous contentez pas d'un accord oral en réunion :
Envoyer un courriel de confirmation sous 24 h résumant les décisions par domaine, avec demande de réponse écrite (« Bon pour accord » ou réserves précises) sous 5 jours ouvrés.

Mettre à jour vos tables de gouvernance dès réception des retours via des UPDATE ciblés (sans réexécuter 00_socle.sql en écrasant l'existant) :
Une fois les signatures recueillies, exécutez la mise à jour ciblée sur prod_governance.registry.ref_data_owners (la vue v_synthese_domaine_c01 et l'onglet 01_Synthèse_Validation refléteront alors le statut validé sans ressaisir l'inventaire) :



>
     -- 1. Enregistrer la validation d'un Data Owner dans ref_data_owners
     UPDATE prod_governance.registry.ref_data_owners
     SET validation_status = 'VALIDE',
         validation_date   = DATE '2026-12-28',
         updated_by        = current_user(),
         updated_at        = current_timestamp()
     WHERE owner_rule_id = 'OWN-01'; -- Adapter selon OWN-01..OWN-04

     -- 2. Consigner un arbitrage ou une réserve dans ref_anomalies_registre
     UPDATE prod_governance.registry.ref_anomalies_registre
     SET analyst_notes = CONCAT(COALESCE(analyst_notes, ''), ' | Validé comité C01 le 28/12/2026 par M. Moreau.'),
         updated_by    = current_user(),
         updated_at    = current_timestamp()
     WHERE anomaly_id = 'ANO-06';
>

# 6- Grille de décision & Fiche de signature (à remplir en séance)

Fiche de validation à mettre à jour servira de preuve de confirmation ou de validation de la cartographie par les owners et surtout des anomalies constatées:

<img width="1826" height="160" alt="image" src="https://github.com/user-attachments/assets/c32f810f-5488-4156-b3c9-8ec2096c86d1" />

Archiver la preuve : sauvegarder le courriel de validation (PDF) et le compte-rendu daté dans le même espace documentaire sécurisé que votre dossier de pré-audit C01.

# Conclusion
Le premier chantier en gouvernance Databricks est la cartographie donnant un inventaire complet de l'existant. Une fois le premier livrable fournit on organise une réunion de présentation des résultats d'audit.Un email doit etre envoyé à chaque Owner pour qu'il valide la cartographie le concernant.
S'il fait un retour favorable ou avec reserve sur les anomalies il faut utiliser une requête SQL pour enregistrer l'information de validation dans la table ref_owner puis produire une preuve de validation(xlxs).
Pour clôturer le chantier 1, il faut traiter les 2 premieres anomalies P0(Critiques à traiter rapidement):

- **Appliquez ACT-01** (Révoquer SELECT à account users sur prod_manufacturing.bronze_mes) pour corriger l'anomalie **ANO 1** (Privilège SELECT accordé à 'account users' sur le schéma bronze_mes exposant les matricules et noms des opérateurs à toute l'entreprise)
  
- **Appliquez ACT-02**(Retirer le binding READ_ONLY de prod_manufacturing vers ws-auto-uat) pour corriger l'anomalie **ANO 2** (Le workspace de recette (ws-auto-uat) possède un binding READ_ONLY vers prod_manufacturing, permettant la lecture de données PII de production en recette).

Nous pouvons vérifier l'impact des actions 1 & 2 à l'aide des requêtes de bindings et de 00_Select Account ussers.sql présent dans 00_Pré-audit:

>
      -- Détecter les bindings de catalogues prod_* vers des workspaces non-prod (à croiser avec workspace_id UAT/DEV)
       SELECT b.catalog_name,
         c.catalog_owner,
         b.workspace_id,
         b.binding_type,
          CASE
           WHEN b.catalog_name LIKE 'prod_%'
            AND b.catalog_name != 'prod_governance'
            AND CAST(b.workspace_id AS STRING) != '<WORKSPACE_ID_PROD>'
           THEN 'ANOMALIE_POTENTIELLE (ANO_UAT_PROD_BINDING)'
           ELSE 'A_VERIFIER'
          END AS pre_diagnostic
       FROM system.information_schema.catalog_workspace_bindings b
       LEFT JOIN system.information_schema.catalogs c
        ON b.catalog_name = c.catalog_name
       WHERE b.catalog_name LIKE 'prod_%'
      ORDER BY b.catalog_name, b.workspace_id;


      -- B. Privilèges ouverts (`account users`) ou nominatifs (`user.*`) en production

      -- Détecter accès à 'account users' ou attributions directes à des utilisateurs sur prod_*
      SELECT 'CATALOG' AS niveau, catalog_name AS cible, grantee, privilege_type
      FROM system.information_schema.catalog_privileges
      WHERE catalog_name LIKE 'prod_%' AND (grantee = 'account users' OR grantee LIKE '%@%')
      UNION ALL
      SELECT 'SCHEMA', CONCAT(catalog_name, '.', schema_name), grantee, privilege_type
       FROM system.information_schema.schema_privileges
      WHERE catalog_name LIKE 'prod_%' AND (grantee = 'account users' OR grantee LIKE '%@%')
      UNION ALL
      SELECT 'TABLE', CONCAT(table_catalog, '.', table_schema, '.', table_name), grantee, privilege_type
      FROM system.information_schema.table_privileges
      WHERE table_catalog LIKE 'prod_%' AND (grantee = 'account users' OR grantee LIKE '%@%')
      ORDER BY niveau, cible, grantee;
>
  
La phase suivante après la validation, enregistrement dans le catalogue de gouvernance et conservation des preuves on peut clôturer le chantier C1 avec les étapes suivantes
