/*==============================================================================================================================================================================================
                                                                   05_Colonnes_&_Sensibilité: Colonnes, Types de Données et Pré-Classification ABAC
                                                             Sources : 
Objectif :
Check list 5/13: Extraire les colonnes et types de données

interroge le catalogue système Unity Catalog de Databricks (system.information_schema.columns) pour produire un inventaire exhaustif des colonnes sur l'ensemble des catalogues accessibles par l'utilisateur (hors objets internes Databricks).

Contrôles à effectuer : 
Catalog sans description / Catalog sans propriétaire clairement identifié / Catalogs techniques non documentés / Catalogs de production / Catalogs de développement ou de test
/ Catalogs contenant des données fournisseurs ou sensibles.
Ne déduisez pas le caractère production d'un catalog uniquement à partir de son nom. Faites valider son environnement par le responsable de plateforme.

Usage en gouvernance Databricks : 
Cette requête sert typiquement à détecter :

Des schémas sans commentaire (COMMENT IS NULL), révélant un manque de documentation / Des propriétaires individuels (prenom.nom@entreprise.com) au lieu de groupes (data-eng-leads, finops-admins), posant un risque lors des départs ou changements d'équipe.
/ Des schémas orphelins ou obsolètes (CREATED ancien et LAST_ALTERED figé, ou schémas dev/test laissés en production).
ie: Lecture rapide de cette simulation : lakehouse_bronze.tmp_test_marie cumule plusieurs signaux de gouvernance à traiter (nommage temporaire en zone Bronze, propriétaire individuel et absence de commentaire), 
tandis que analytics_prod.marketing nécessite simplement l'ajout d'un COMMENT

Alimentation du livrable : Requête SQL d'extraction & persistance dans L01_asset_inventory 
==============================================================================================================================================================================================*/


SELECT
  table_catalog,
  table_schema,
  table_name,
  ordinal_position,
  column_name,
  full_data_type,
  is_nullable,
  comment
FROM system.information_schema.columns
WHERE table_catalog IN ('prod_manufacturing', 'prod_supply_chain', 'prod_rd_qualite') --On peut filtrer sur TABLE_CATALOG <> '__databricks_internal'
ORDER BY table_catalog, table_schema, table_name, ordinal_position;
