
# ANO-07 — Contrôle de la dérive DEV / UAT / PROD dans Databricks

## 1. Présentation du contrôle

Dans le cadre de la gouvernance Databricks, le contrôle ANO-07 – Dérive DEV / UAT / PROD vise à vérifier que les différents environnements (Développement, Recette et Production) présentent une cohérence structurelle et fonctionnelle pour les objets critiques de la plateforme.

L'objectif est de s'assurer que les objets déployés en DEV, UAT et PROD correspondent aux mêmes définitions, afin d'éviter :

Des différences de structure entre les tables.

Des colonnes manquantes ou supplémentaires.

Des différences de types de données.

Des écarts dans les vues et leurs définitions SQL.

Des divergences dans les configurations des jobs et des pipelines.

Des différences dans les dépendances entre les traitements.

Des modifications effectuées directement en PROD sans être répercutées dans les autres environnements ou dans le code source.

Principe du contrôle : DEV, UAT et PROD doivent être alignés sur une même version de référence des objets critiques, tout en autorisant les différences de configuration propres à chaque environnement (catalogue, schéma, chemins de stockage, secrets, ressources, etc.).

De façon plus claire il ne doit y avoir une table créée directement dans PROD sans passer par DEV et UAT.

## 2. Techniques de contrôle à utiliser

Je recommande de combiner cinq techniques complémentaires pour obtenir des éléments de preuve fiables.

### Technique 1 — Inspection du Catalog Explorer

Objectif : vérifier visuellement que les objets critiques existent dans les trois environnements et possèdent les mêmes caractéristiques structurelles.

Où regarder ?

Dans Databricks :

- Ouvrir le workspace DEV.

- Accéder à Catalog Explorer.

- Sélectionner le catalogue et les schémas concernés.

- Identifier les tables, vues et autres objets critiques.

Répéter l'opération dans UAT et PROD.

<img width="956" height="468" alt="image" src="https://github.com/user-attachments/assets/e1b59485-31c1-455b-b7e3-ca31299abf5d" />

**Éléments de preuve à collecter :**

- Captures d'écran du Catalog Explorer dans les trois environnements.

- Liste des objets présents dans chaque environnement.

- Liste des objets manquants ou supplémentaires.

- Identification des différences de structure.

<img width="896" height="242" alt="image" src="https://github.com/user-attachments/assets/fa5974fc-a83c-47b3-9d30-b4753c8ea32b" />
