# Validation de la cartographie

Après la phase de pré-audit chaque Data owner doit confirmer(valider) si la cartographie reflète réellement l'existant dans son métier. Sa décision repose sur l'onglet 01_Synthèse_Validation donnant pour chaque catalog:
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

**Participants :**

- M. Laurent Moreau (Directeur Industriel — prod_manufacturing)

- Mme Claire Lefèvre (Directrice Supply Chain — prod_supply_chain)

- M. Henri Delacroix (Directeur Qualité & R&D — prod_rd_qualite et silver_qualite)

- Lead Gouvernance / Architecte Databricks / CDO (animation et mise à jour des référentiels) Tanor

# 2. Synthèse chiffrée à présenter par domaine

Le fichier de synthèse à présenter correspond à l'onglet **01_Synthèse_Validation**

<img width="1801" height="203" alt="image" src="https://github.com/user-attachments/assets/f48e5b0c-5ec5-4545-be70-a37aeb0ec40e" />

# 3. Points de revue et décisions attendues par Data Owner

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

# 4- Grille de décision & Fiche de signature (à remplir en séance)

<img width="1826" height="160" alt="image" src="https://github.com/user-attachments/assets/c32f810f-5488-4156-b3c9-8ec2096c86d1" />

# 5. Requête SQL pour enregistrer la validation dans ref_data_owners après la réunion

Une fois les signatures recueillies, exécutez la mise à jour ciblée sur prod_governance.registry.ref_data_owners (la vue v_synthese_domaine_c01 et l'onglet 01_Synthèse_Validation refléteront alors le statut validé sans ressaisir l'inventaire) :


>
    -- Exemple d'enregistrement des validations après le comité C01
    UPDATE prod_governance.registry.ref_data_owners
    SET validation_status = 'VALIDE_AVEC_RESERVES',
        validation_date   = current_date(),
        updated_by        = current_user(),
        updated_at        = current_timestamp()
    WHERE owner_rule_id IN ('OWN-01', 'OWN-02', 'OWN-03', 'OWN-04');

    -- Vérification de la synthèse consolidée
    SELECT *
    FROM prod_governance.registry.v_synthese_domaine_c01
    ORDER BY catalogue_uc;
    ```[cite: 1, 4]

>
