# Row-Level Security — RLS dans Unity Catalog

Dans Databricks Unity Catalog, la sécurité au niveau des lignes (Row-Level Security — RLS) repose sur une fonction SQL (UDF) retournant un booléen (TRUE pour afficher la ligne, FALSE pour l'exclure), rattachée aux tables via ALTER TABLE ... SET ROW FILTER (ou centralisée via des politiques ABAC lorsque vous avez de nombreuses tables partageant une colonne normalisée).
