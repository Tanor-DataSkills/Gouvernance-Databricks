Referentiel de tags des tables et colonnes

<img width="1855" height="364" alt="image" src="https://github.com/user-attachments/assets/8077eab9-3c61-4346-b608-b14358cc090a" />

>
     -- 1. Tags sur la Fact table OEE (cloisonnement multi-usines)
      ALTER TABLE prod_manufacturing.gold_oee.fact_oee_journalier
      SET TAGS ('criticality' = 'HAUTE', 'domain' = 'manufacturing', 'abac_rls' = 'site_usine');

      ALTER TABLE prod_manufacturing.gold_oee.fact_oee_journalier
      ALTER COLUMN code_usine SET TAGS ('site_usine' = 'MULTI_SITES', 'abac_key' = 'row_filter');

     -- 2. Tags PII sur badges opérateurs
      ALTER TABLE prod_manufacturing.bronze_mes.raw_operator_badges
      SET TAGS ('criticality' = 'CRITIQUE', 'regulatory' = 'RGPD');

      ALTER TABLE prod_manufacturing.bronze_mes.raw_operator_badges
      ALTER COLUMN matricule SET TAGS ('pii_type' = 'matricule');

     -- 3. Tags PII sur contacts fournisseurs (adapter les noms de colonnes si besoin)
      ALTER TABLE prod_supply_chain.bronze_achats.raw_supplier_contacts
      SET TAGS ('criticality' = 'CRITIQUE', 'regulatory' = 'RGPD');

      ALTER TABLE prod_supply_chain.bronze_achats.raw_supplier_contacts
      ALTER COLUMN email SET TAGS ('pii_type' = 'email');

      ALTER TABLE prod_supply_chain.bronze_achats.raw_supplier_contacts
      ALTER COLUMN iban SET TAGS ('pii_type' = 'iban');

    -- 4. Tags VIN / Traçabilité IATF 16949
      ALTER TABLE prod_rd_qualite.gold_tracabilite_pieces.genealogie_pieces_securite
      SET TAGS ('criticality' = 'CRITIQUE', 'regulatory' = 'IATF_16949_15Y_RGPD');

      ALTER TABLE prod_rd_qualite.gold_tracabilite_pieces.genealogie_pieces_securite
      ALTER COLUMN vin SET TAGS ('pii_type' = 'vin');
>
