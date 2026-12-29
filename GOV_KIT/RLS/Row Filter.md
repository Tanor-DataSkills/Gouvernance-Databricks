
Dans le cadre d'un projet de gouvernance databricks.Nous souhaitons mettre en place une politique de RLS qui sera un mécanisme de filtrage des lignes (Row-Level Security ou RLS) de telle sorte qu'un utilisateur ne peut consulter que les données d'une usine pour laquelle il possède une habilitation.
Basez votre travaille sur un environnement Databricks disposant des données de production qui alimentent des dashboards. L'entreprise dispose des usines dans chaque region de France.
Procédez pas à pas pour implémenter la solution.

Créer une table habilitation_usine à partir des informations sur les users dans databricks( id, userName, displayName, Active et groups) annuaire_users et prod_usine.governance.groupe_usine_mapping. Proposez des sorties(10 lignes) en exemple si possible pour chaque requete.
Prévoyez aussi 2 groupes(platform_admins, direction_nationale_prod) devant avoir un accès global.
La requete pour créer la table annuaire_users est la suivante:

>
     WITH user_groups AS (
     SELECT
     pg.child_id AS user_id,
     COLLECT_SET(g.display_name) AS groups
     FROM system.access.parent_groups_latest pg
     JOIN system.access.principals_latest g
     ON g.principal_id = pg.parent_id
     AND g.principal_type = 'GROUP'
     AND g.delete_time IS NULL
     WHERE pg.delete_time IS NULL
     GROUP BY pg.child_id
     )
     SELECT
     u.principal_id AS id,
     u.email AS userName,
     u.display_name AS displayName,
     (u.status = 'ACTIVE') AS active,
     COALESCE(ug.groups, ARRAY()) AS groups
     FROM system.access.principals_latest u
     LEFT JOIN user_groups ug
     ON ug.user_id = u.principal_id
     WHERE u.principal_type = 'USER'
     AND u.delete_time IS NULL;
>
