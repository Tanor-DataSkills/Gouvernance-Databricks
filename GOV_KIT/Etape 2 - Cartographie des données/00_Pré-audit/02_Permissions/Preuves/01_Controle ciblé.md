# Preuves complémentaires

>
    --Vérifier les permissions sur le schema
     SHOW GRANTS ON SCHEMA
     prod_manufacturing.bronze_mes;
>

<img width="799" height="158" alt="image" src="https://github.com/user-attachments/assets/9a7f070c-a2fc-40fe-b4c4-6bf6402c95e0" />

Cette requete retourne uniquement les privilèges posés explicitement sur ce schéma (et non l’héritage complet provenant du catalogue ou des règles implicites sur les tables enfants).

account users → SELECT sur SCHEMA (alerte majeure)

Confirme un accès large à la couche Bronze (bronze_mes), qui contient typiquement des données brutes MES (identifiants opérateurs, badges, ordres de fabrication, horodatages) souvent moins filtrées que Silver/Gold. Dans system.information_schema.table_privileges, c’est ce type de grant qui produit des lignes avec inherited_from = 'SCHEMA'.

>
     --Vérifier ensuite les permissions sur les tables sensibles :
     SHOW GRANTS ON TABLE
     prod_manufacturing.bronze_mes.raw_operator_badges;
>

<img width="894" height="161" alt="image" src="https://github.com/user-attachments/assets/479e10f6-cf94-4034-bb84-d818a5af6bfe" />

Affiche les privilèges explicitement posés sur cette table (et non ceux hérités du schéma bronze_mes, du catalogue prod_manufacturing ou du metastore).

account users → SELECT explicite sur raw_operator_badges (critique)

Cumule l’alerte du tour précédent (SELECT hérité du schéma bronze_mes) avec un grant direct au niveau table : même si le schéma est nettoyé, l’accès reste ouvert tant que ce privilège n’est pas révoqué. Sur une table de badgeages opérateurs en Bronze, le risque PII / RGPD est maximal.

>
       --Vérification des données personnelles
       DESCRIBE TABLE EXTENDED
       prod_manufacturing.bronze_mes.raw_operator_badges;
>


>
       --Puis examiner les colonnes :
       DESCRIBE TABLE
      prod_manufacturing.bronze_mes.raw_operator_badges;
>
