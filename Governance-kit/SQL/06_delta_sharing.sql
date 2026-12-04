-- 06_delta_sharing.sql : open sharing (recipients non-Databricks) pour fournisseurs
CREATE SHARE IF NOT EXISTS share_scorecard_fournisseurs
  COMMENT 'Scorecard qualité/livraison Tier-1/2 (aucune PII)';

-- Vue d'isolation par recipient. Vérifier la prise en charge de current_recipient() sur votre metastore.
CREATE OR REPLACE VIEW prod_governance.sharing.v_scorecard_par_fournisseur AS
SELECT fournisseur_id, mois, otd_pct, ppm_defauts, note_globale
FROM prod_supply_chain.gold_fournisseurs.scorecard_fournisseur
WHERE fournisseur_id = current_recipient('fournisseur_id');

ALTER SHARE share_scorecard_fournisseurs ADD VIEW prod_governance.sharing.v_scorecard_par_fournisseur;

-- Onboarding d'un recipient (modèle)
CREATE RECIPIENT IF NOT EXISTS rcp_frn_00421
  COMMENT 'Fonderie Rhodanienne SAS - contact technique - DPA signé le <date> - validé DPO'
  PROPERTIES (fournisseur_id = 'FRN-00421');
GRANT SELECT ON SHARE share_scorecard_fournisseurs TO RECIPIENT rcp_frn_00421;

DESCRIBE RECIPIENT rcp_frn_00421;                  -- lien d'activation à transmettre par canal sécurisé
SHOW GRANTS ON SHARE share_scorecard_fournisseurs;
SHOW ALL IN SHARE share_scorecard_fournisseurs;

-- Offboarding
-- REVOKE SELECT ON SHARE share_scorecard_fournisseurs FROM RECIPIENT rcp_frn_00421;
-- DROP RECIPIENT IF EXISTS rcp_frn_00421;

-- Revue trimestrielle : inventaire des recipients
SELECT * FROM system.information_schema.recipients;  -- si disponible ; sinon SHOW RECIPIENTS
