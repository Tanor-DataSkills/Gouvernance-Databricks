
                                      Conclusion d'audit — Texte prêt à intégrer au rapport
                                      

Conclusion du contrôle ANO-01 — Permission SELECT sur account users


Résultat du contrôle : ANOMALIE CONFIRMÉE (sur la base des éléments simulés).

Les vérifications réalisées dans Databricks Workspace, au travers du Catalog Explorer et des permissions Unity Catalog, mettent en évidence l'attribution du privilège SELECT au groupe système account users sur le schéma prod_manufacturing.bronze_mes.

Cette permission est également retrouvée au niveau de la table prod_manufacturing.bronze_mes.raw_operator_badges, par héritage des droits du schéma parent.

La table concernée est susceptible de contenir des données à caractère personnel relatives aux opérateurs, notamment des matricules et des identifiants de badges.

L'attribution de ce privilège à un groupe système regroupant les utilisateurs du compte Databricks entraîne un risque d'élargissement excessif des habilitations et d'accès non justifié aux données de production.

Cette situation constitue un écart au principe du moindre privilège et présente un risque au regard :

C01 : maîtrise des habilitations et limitation des accès aux utilisateurs autorisés.
C03 : protection des données personnelles par des politiques d'accès et de masquage.
RGPD – Article 5 : respect des principes de confidentialité et de minimisation des données.
RGPD – Article 32 : mise en œuvre de mesures techniques et organisationnelles appropriées pour garantir la sécurité des données personnelles.

Risque identifié : exposition potentielle des données personnelles des opérateurs à des utilisateurs ne disposant pas d'une justification métier pour y accéder.

Recommandation :

Supprimer le privilège SELECT attribué au groupe account users sur les catalogues, schémas et tables de production concernés.

Réattribuer les droits de consultation exclusivement à des groupes métiers explicitement autorisés, sur la base du besoin d'en connaître.

Mettre en place une revue périodique des permissions Unity Catalog et vérifier l'absence de nouvelles attributions excessives sur les données sensibles.

Conclusion finale : l'anomalie ANO-01 est considérée comme avérée lorsque les permissions identifiées sont confirmées comme effectives et qu'aucune justification métier ou mesure compensatoire appropriée ne permet de légitimer cet accès généralisé.
