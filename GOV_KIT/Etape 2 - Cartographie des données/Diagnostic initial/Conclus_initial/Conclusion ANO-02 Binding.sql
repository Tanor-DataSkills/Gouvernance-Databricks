ANO-02 — Binding PROD vers workspace UAT

P0 — Critique
Anomalie confirmée
Les vérifications simulées mettent en évidence un binding actif entre le workspace UAT ws-auto-uat et le catalogue de production prod_manufacturing, avec un niveau d'accès READ_ONLY.

Risque identifié

L'existence de ce binding permet potentiellement à des utilisateurs ou traitements disposant des privilèges Unity Catalog nécessaires de consulter les données de production depuis un environnement de recette.

Cette configuration contrevient à l'objectif de séparation des environnements DEV, UAT et PROD.
