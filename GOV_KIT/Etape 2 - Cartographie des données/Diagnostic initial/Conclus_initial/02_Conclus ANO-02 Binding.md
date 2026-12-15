                                                    Formulation prête à intégrer dans le rapport d'audit

ANO-02 — Binding PROD vers workspace UAT

Criticité : CRITIQUE — P0

Constat :

L'analyse de la configuration Unity Catalog met en évidence un rattachement du workspace ws-auto-uat au catalogue de production prod_manufacturing.

La consultation des Workspace bindings révèle la présence d'un binding actif entre ces deux ressources, configuré en mode READ_ONLY.

Éléments probants :

Account Console : identification du workspace ws-auto-uat et de son association au metastore.
Catalog Explorer : identification du catalogue prod_manufacturing comme ressource de production.
Workspace bindings : présence explicite de ws-auto-uat avec une autorisation READ_ONLY.

Analyse du risque :

Bien que le binding soit limité à la lecture, cette configuration autorise potentiellement la consultation des données de production depuis un environnement UAT, sous réserve des privilèges Unity Catalog applicables.

Cette situation remet en cause le principe d'étanchéité entre les environnements et expose les données de production à un environnement qui ne devrait pas y accéder.

Conclusion :

L'anomalie ANO-02 est considérée comme CONFIRMÉE au regard des éléments de configuration observés dans les sorties simulées.

Action corrective attendue :

Supprimer le binding entre ws-auto-uat et prod_manufacturing, puis réaliser un contrôle complémentaire des privilèges Unity Catalog afin de confirmer l'absence de tout accès résiduel aux données de production depuis UAT.

Critère de clôture :

Absence de ws-auto-uat dans les Workspace bindings du catalogue prod_manufacturing et vérification de l'impossibilité d'accéder aux données PROD depuis le workspace UAT.
