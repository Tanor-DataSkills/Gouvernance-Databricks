
/*Tests A&B
A- Identifier les données accessibles par utilisateur

B-Comparer les résultats entre deux utilisateurs

Réaliser le même test avec : Un utilisateur autorisé uniquement sur l'usine 01 / Un utilisateur autorisé uniquement sur l'usine 02 / Un administrateur autorisé sur toutes les usines.*/

SELECT
    plant_id,
    COUNT(*) AS nb_enregistrements
FROM production.oee.indicateurs_oee
GROUP BY plant_id
ORDER BY plant_id;

--Test C 
-- Vérifier l'accès direct à la table source( Il faut également vérifier que les utilisateurs ne peuvent pas contourner les restrictions en interrogeant directement la table physique).
SELECT *
FROM production.oee.indicateurs_oee
WHERE plant_id = 'USINE_02';
