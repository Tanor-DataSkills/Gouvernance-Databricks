
--Tests A&B
SELECT
    plant_id,
    COUNT(*) AS nb_enregistrements
FROM production.oee.indicateurs_oee
GROUP BY plant_id
ORDER BY plant_id;

--Test C
SELECT *
FROM production.oee.indicateurs_oee
WHERE plant_id = 'USINE_02';
