ANO-05 – Tables PII sans description SQL ni Data Owner

Objectif du contrôle

Identifier les tables contenant des données à caractère personnel (PII) qui ne disposent pas d'une description SQL et/ou d'un Data Owner identifié, afin de garantir la documentation du patrimoine de données, la responsabilisation métier et la traçabilité des traitements.

Méthodologie de contrôle

Le contrôle repose sur une approche combinant consultation manuelle et analyse SQL des métadonnées Unity Catalog.

Les principales étapes sont :

Identifier les tables contenant des données personnelles à partir des tags de classification PII, des fonctionnalités de détection automatique et, en complément, de l'analyse des noms de colonnes.
Interroger les vues système Unity Catalog afin de récupérer les descriptions des tables et les informations relatives aux Data Owners.
Identifier les tables dont la description SQL est absente ou vide.
Identifier les tables pour lesquelles aucun Data Owner métier n'est renseigné.
Croiser les résultats afin d'identifier les tables présentant les deux anomalies.

Critères de non-conformité

Une table est considérée non conforme lorsque :

Elle contient au moins une donnée personnelle identifiée comme PII.
Sa description SQL est absente ou vide.
Aucun Data Owner métier n'est renseigné.

Résultats attendus

Le contrôle produit une liste exhaustive des tables non conformes avec leur catalogue, schéma, nom, colonnes PII identifiées, description SQL et Data Owner.

Actions correctives

Compléter la description SQL de chaque table concernée.
Affecter un Data Owner métier.
Vérifier et compléter les tags de classification PII.
Documenter la finalité du traitement.
Mettre en place un contrôle automatisé et périodique dans Databricks Workflows.

Principe de gouvernance associé

Data Ownership, responsabilité métier, documentation obligatoire, transparence des traitements et classification des données.
