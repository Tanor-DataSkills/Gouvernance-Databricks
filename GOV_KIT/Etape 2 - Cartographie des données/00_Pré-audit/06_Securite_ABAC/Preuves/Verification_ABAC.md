# Preuves présence ABAC sur Catalog ou schema

> [!NOTE]
> Avec Databricks il est possible d'appliquer une politique de restriction de lignes sans passer par les RLS: on parle de ABAC Policies appliquable sur le catalogue ou le schéma hébéergeant la table et non  directement sur la table.

Il est important de vérifier si éventuellement des politiques ABAC (Attribute-Based Access Control) sont associées ou pas au catalogue ou au schéma. Ces politiques peuvent appliquer des restrictions de lignes sans qu'un Row Filter soit directement attaché à chaque table. Databricks recommande cette approche pour centraliser les règles de filtrage lorsque nous avons un nombre très élevé de tables(rls sur un millier de table peut etre compliqué). 

<img width="913" height="537" alt="image" src="https://github.com/user-attachments/assets/495a597a-9d82-449b-96c8-82e8f8b35d75" />
