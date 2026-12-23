# Preuves que les les filters function SQL sont correctes


Un Row Filter Databricks repose notamment sur une fonction SQL (UDF) qui détermine quelles lignes peuvent être consultées.

Pour identifier les fonctions associées, utiliser les résultats de INFORMATION_SCHEMA.ROW_FILTERS.

Puis examiner la définition de chaque fonction : à répéter pour chaque fonction row_filter identifiée dans Technique 2
 
>
     DESCRIBE FUNCTION EXTENDED
     production.security.filter_by_plant;
>

<img width="855" height="693" alt="image" src="https://github.com/user-attachments/assets/ff286d61-fd7b-4d86-84d0-52bb1fd1b2b4" />


Vérifier que la logique prend en compte :

- L'identité de l'utilisateur connecté.

- Les groupes auxquels il appartient.

- Les usines autorisées.

- La colonne identifiant l'usine dans la table.

Par exemple, une fonction de filtrage doit conceptuellement appliquer la règle suivante :

Utilisateur A → Usine 01

Utilisateur B → Usine 02

Utilisateur C → Usines 01 et 02

L'objectif est de s'assurer que le filtrage repose sur les habilitations réelles et non sur une simple condition statique.
