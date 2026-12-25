--Requête SQL 4 — Inventaire des Jobs et de leurs identités**


     WITH jobs_latest AS (
         SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY workspace_id, job_id
            ORDER BY change_time DESC
        ) AS rn
         FROM system.lakeflow.jobs
     )

    SELECT
    workspace_id,
    job_id,
    name AS job_name,
    creator_user_name,
    run_as_user_name,
    run_as,
    change_time AS last_modified,
         CASE
             WHEN run_as_user_name LIKE '%@%'
               THEN 'IDENTITE NOMINATIVE'
             WHEN run_as_user_name IS NULL
            THEN 'IDENTITE NON RENSEIGNEE'
          ELSE 'IDENTITE TECHNIQUE OU GROUPE A VERIFIER'
      END AS run_as_classification
     FROM jobs_latest
    WHERE rn = 1
    AND delete_time IS NULL
    ORDER BY run_as_classification, job_name;
