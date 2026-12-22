# ANO-06 — ANO_MISSING_RLS

## 1. Objectif du contrôle

Dans le cadre de votre projet de gouvernance Databricks, l'objectif est de vérifier qu'il n'existe pas de défaut de cloisonnement des données OEE entre les différentes usines.

Le contrôle ANO-06 vise à confirmer qu'un utilisateur autorisé à consulter les indicateurs d'une usine ne peut pas accéder aux données des autres usines sans habilitation appropriée.

Il faut donc vérifier l'existence et l'efficacité des mécanismes de sécurité au niveau des lignes (Row-Level Security — RLS).

Point important : l'absence de filtre RLS ne signifie pas automatiquement qu'une vulnérabilité est exploitable. Il faut également vérifier si le cloisonnement est assuré par un autre mécanisme, par exemple des tables ou des vues distinctes avec des permissions spécifiques.

## 2- Démarche de vérification :

1- Identifier les tables et vues de production contenant les indicateurs OEE.

2- Identifier les colonnes permettant de distinguer les usines.

3- Consulter INFORMATION_SCHEMA.ROW_FILTERS pour rechercher les filtres de lignes associés aux tables.

4- Examiner les fonctions SQL de filtrage et les éventuelles politiques ABAC.

5- Vérifier les permissions accordées aux utilisateurs et aux groupes avec SHOW GRANTS.

6- Exécuter des requêtes SQL avec plusieurs comptes utilisateurs afin de vérifier les données réellement accessibles.

7- Vérifier qu'un accès direct aux tables sources ne permet pas de contourner le cloisonnement.


## 3. Consultation manuelle dans Databricks

### Technique 1 — Inspection des tables de production

Objectif : identifier les tables qui contiennent les indicateurs OEE et vérifier si elles disposent d'un attribut permettant de distinguer les usines.



## Condition de déclaration de l'anomalie :

L'anomalie ANO_MISSING_RLS est confirmée lorsqu'aucun mécanisme de cloisonnement efficace n'est identifié et que les tests démontrent qu'un utilisateur peut consulter des données d'usines pour lesquelles il ne dispose pas d'habilitation.

## Éléments de preuve à conserver :

- Captures de Catalog Explorer.
- Résultats des requêtes SQL sur les Row Filters.
- Définitions des fonctions de sécurité.
- Résultats des contrôles de permissions.
- Résultats des tests d'accès inter-usines.
- Identification des tables et utilisateurs concernés.
