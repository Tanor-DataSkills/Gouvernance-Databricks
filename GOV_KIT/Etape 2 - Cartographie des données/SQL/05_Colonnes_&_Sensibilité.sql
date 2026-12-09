/*==============================================================================================================================================================================================
                                                                   05_Colonnes_&_Sensibilité: Colonnes, Types de Données et Pré-Classification ABAC

                                                                                  Sources : system.information_schema.columns
Objectif :
Check list 5/13: Extraire les colonnes et types de données

interroge le catalogue système Unity Catalog de Databricks (system.information_schema.columns) pour produire un inventaire exhaustif des colonnes sur l'ensemble des catalogues accessibles par l'utilisateur (hors objets internes Databricks).

Alimentation du livrable : Requête SQL d'extraction & persistance dans L01_columns_catalog (alimentation Onglet 05_Colonnes_&_Sensibilité)
==============================================================================================================================================================================================*/

INSERT OVERWRITE prod_governance.registry.L01_columns_catalog
SELECT current_date() AS snapshot_date,
       table_catalog,
       table_schema,
       table_name,
       ordinal_position,
       column_name,
       full_data_type,
       is_nullable,
       COALESCE(comment, '') AS column_comment,
       CASE
         WHEN column_name RLIKE '(matricule|nom_prenom|email|telephone|vin|gps)' THEN 'PII_DIRECT (RGPD)'
         WHEN column_name RLIKE 'iban' THEN 'FINANCE_SENSIBLE'
         WHEN column_name RLIKE '(numero_serie|lot_matiere|cote_mesuree|pression_freinage|date_fabrication)' THEN 'IATF_16949_SECURITE'
         WHEN column_name = 'code_usine' THEN 'RLS_SITE (Sécurité)'
         ELSE 'Standard'
       END AS regulatory_class,
       CASE
         WHEN column_name RLIKE 'matricule' THEN 'pii_type = ''matricule'''
         WHEN column_name RLIKE 'nom_prenom' THEN 'pii_type = ''identite'''
         WHEN column_name RLIKE 'email' THEN 'pii_type = ''email'''
         WHEN column_name RLIKE 'telephone' THEN 'pii_type = ''telephone'''
         WHEN column_name RLIKE 'iban' THEN 'pii_type = ''iban'''
         WHEN column_name RLIKE 'vin' THEN 'pii_type = ''vin'''
         WHEN column_name RLIKE 'gps' THEN 'pii_type = ''gps'''
         WHEN column_name = 'code_usine' THEN 'site_usine'
         ELSE '—'
       END AS target_abac_tag
FROM system.information_schema.columns
WHERE table_catalog IN ('prod_manufacturing', 'prod_supply_chain', 'prod_rd_qualite') --On peut filtrer sur TABLE_CATALOG <> '__databricks_internal'
  AND table_schema != 'information_schema';
