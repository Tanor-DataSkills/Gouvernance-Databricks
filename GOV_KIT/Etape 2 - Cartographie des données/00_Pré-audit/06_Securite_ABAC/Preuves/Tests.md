# Preuves de tests

Test SQL pour confirmer l'efficacité du cloisonnement

Cette étape est indispensable : il ne suffit pas de constater la présence d'un filtre dans les métadonnées. Il faut vérifier son comportement réel.

En quelque sorte il faut vérifier si les RLS constatés produisent effectivement les résultats escomptés; il faut exécuter des requêtes SQL avec plusieurs comptes utilisateurs afin de vérifier les données réellement accessibles.
Il faut appliquer 3 types de tests:

### Test A — Identifier les données accessibles par utilisateur

Exécuter la requête avec un compte utilisateur de l'usine 01 :

>
    SELECT
        plant_id,
        COUNT(*) AS nb_enregistrements
    FROM production.oee.indicateurs_oee
    GROUP BY plant_id
    ORDER BY plant_id;
>

> [!NOTE]
> ### Résultat de test attendu si le cloisonnement fonctionne :

<img width="860" height="173" alt="image" src="https://github.com/user-attachments/assets/bb148e1a-b290-4542-bdc1-0829256867de" />

> [!NOTE]
> ### Résultat de test potentiellement révélateur d'une anomalie :

<img width="866" height="262" alt="image" src="https://github.com/user-attachments/assets/79442a4b-0535-4acb-aed9-ec6cb17b7c65" />

Le test doit être exécuté avec un véritable compte utilisateur représentatif, et non uniquement avec un compte administrateur.

### Test B — Comparer les résultats entre deux utilisateurs

Réaliser le même test avec :

- Un utilisateur autorisé uniquement sur l'usine 01.

- Un utilisateur autorisé uniquement sur l'usine 02.

- Un administrateur autorisé sur toutes les usines.

Vérifier que chaque utilisateur dispose exclusivement de son périmètre autorisé.

> [!NOTE]
> ### Attention : deux utilisateurs différents doivent ouvrir leurs propres sessions Databricks. Modifier simplement une variable SQL ne permet pas de simuler leur identité réelle.

## Test C — Vérifier l'accès direct à la table source

Il faut également vérifier que les utilisateurs ne peuvent pas contourner les restrictions en interrogeant directement la table physique.

Exemple :

>
    SELECT *
    FROM production.oee.indicateurs_oee
    WHERE plant_id = 'USINE_02';
>

**Ce test doit être réalisé avec le compte de l'utilisateur autorisé uniquement sur l'usine 01.**

> [!NOTE]
> ### Résultat attendu : aucune donnée de l'usine 02 ne doit être retournée.

Si les données sont retournées, il existe un risque de cloisonnement insuffisant.

<img width="900" height="492" alt="image" src="https://github.com/user-attachments/assets/d32d7c12-0fa8-4b7d-a3a1-fb8ee1fe5a6e" />


<img width="919" height="706" alt="image" src="https://github.com/user-attachments/assets/bdeacfef-db23-476f-8026-4b8a23ca347d" />

> [!NOTE]
> ### Il faut garder chaque cas de test et ses résultats comme preuve
