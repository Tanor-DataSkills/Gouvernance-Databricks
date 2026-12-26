# Preuves à conserver :

- Export JSON des bindings par catalogue.

- Captures Account Console

- Liste des Workspace IDs

- Mapping DEV/UAT/PROD validé

- Politique de binding approuvée par l'administrateur UC

---

### Captures Account Console

<img width="1175" height="398" alt="image" src="https://github.com/user-attachments/assets/e547c436-e2dc-493d-9993-e80e7b50c3e7" />


---

<img width="928" height="648" alt="image" src="https://github.com/user-attachments/assets/01346501-bc1f-461b-945c-f63193b29831" />



Action ACT-02 : retirer le binding et mettre à disposition des données anonymisées dans uat_manufacturing.

Recommandation de remédiation :

Supprimer le binding ws-auto-uat du catalogue prod_manufacturing, si aucun besoin métier exceptionnel et formellement approuvé ne le justifie.

Vérifier les autres bindings des catalogues PROD afin d'identifier d'éventuelles expositions similaires.

Contrôler les privilèges Unity Catalog (USE CATALOG, USE SCHEMA, SELECT, etc.).

Vérifier les éventuels accès indirects via des groupes, des tables partagées ou d'autres mécanismes.

Conserver une preuve après correction démontrant l'absence du workspace UAT dans les bindings du catalogue PROD.
