### ANO-02 — Binding PROD vers workspace UAT

**A- Anomalie recherchée :** 

Accès non autorisé aux données de production depuis un environnement de recette.

**Actif concerné:** ws-auto-uat → prod_manufacturing

**B- Objectif de gouvernance**

Assurer l'étanchéité entre les environnements DEV, UAT et PROD. Empêcher la consultation des données de production depuis les environnements de recette.

**Principe de gouvernance:** Principe d'étanchéité entre les environnements

**C- Consultation manuelle :**

**Dans Account Console :**

L'objectif est de voir d'abord quel metastore est lié au workspace ws-auto-uat

1- Ouvrir **Workspaces**

2- Sélectionner **ws-auto-uat**

3- Identifier son **workspace ID**

4- Consulter **les paramètres Unity Catalog** et **les associations de metastore**

Exemple de sortie pour ws-auto-uat:

<img width="911" height="779" alt="image" src="https://github.com/user-attachments/assets/cceee4f4-c44a-41c1-8932-9a9c7d74df45" />


**Explication et interprétation :**

Ces informations obtenues depuis Account Console permettent d'identifier le workspace UAT et son rattachement à Unity Catalog.

La sortie simulée indique que le workspace ws-auto-uat est associé au metastore metastore-prod-001, supposé être le metastore utilisé pour les données de production.

Ce rattachement constitue un premier indice de risque, mais ne suffit pas à lui seul à démontrer une exposition des données PROD.

En effet, plusieurs workspaces peuvent légitimement partager un même metastore Unity Catalog. L'isolation des accès est notamment assurée par les Workspace bindings.

**Conclusion 1 :** Présence d'un rattachement potentiellement sensible entre le workspace UAT et le metastore de production. Une vérification des bindings est nécessaire.

**Dans Catalog Explorer :**

L'objectif est de voir quels autres workspace peut accéder aux catalogues qui sont dans le workspace Prod et avec quels type d'autorisations.

1- Sélectionner le catalog de production **prod_manufacturing**

2- Consulter **les paramètres de Workspace bindings** depuis l'onglet workspace


<img width="1175" height="398" alt="image" src="https://github.com/user-attachments/assets/6b01aa03-7a1a-49d5-b7f9-d5058fbae4a7" />


3- On peut aussi rechercher **ws-auto-uat** si on le retrouve pas sur la liste

4- Vérifier si **le binding est en READ seule ou en READ & WRITE**

En consultant l'affichage on voit la liste des workspaces autorisés et leur niveau d'accès.

Pour renforcer la preuve, il est recommandé de conserver une capture de l'écran Workspace bindings du catalogue.

<img width="853" height="323" alt="image" src="https://github.com/user-attachments/assets/235d0bd5-9d52-4eaa-aa53-6d520dc73ffd" />


<img width="493" height="235" alt="image" src="https://github.com/user-attachments/assets/3c891059-b872-4368-9069-70a43aff2844" />


**Explication et interprétation :**

Ces informations obtenues depuis Catalog Explorer permettent de confirmer que le catalogue `prod_manufacturing` correspond bien à un catalogue de production.

La présence de ws-auto-uat dans la liste des Workspace bindings démontre que ce workspace est explicitement autorisé à accéder au catalogue.

Le niveau d'autorisation simulé est Read Only.

Cela signifie que le workspace UAT peut potentiellement consulter les données de production, mais ne peut pas les modifier via ce binding.

Il est important de distinguer :

Read Only : accès en lecture au catalogue depuis le workspace autorisé.

Read & Write : accès en lecture et en écriture au catalogue depuis le workspace autorisé.

Not bound : absence d'autorisation de binding pour ce workspace.

**Conclusion 2 :** Le workspace UAT dispose d'un binding explicite vers le catalogue PROD. Le mode Read Only limite les possibilités de modification, mais ne garantit pas l'étanchéité des données entre les environnements.


**D- Diagnostic SQL**

>
    DESCRIBE CATALOG EXTENDED
    prod_manufacturing;
>

Cette commande permet d'examiner les propriétés du catalogue, mais ne remplace pas la consultation des bindings au niveau Catalog Explorer ou des API d'administration.

**Synthèse des preuves et conclusions**

<img width="882" height="169" alt="image" src="https://github.com/user-attachments/assets/67bd5851-d7dd-4fb9-9115-63e79bac2ffd" />

**Preuve attendue :**

- Workspace : ws-auto-uat

- Catalog : prod_manufacturing

- Binding : READ_ONLY

**Action ACT-02 :** retirer le binding et mettre à disposition des données anonymisées dans uat_manufacturing.


**Recommandation de remédiation :**

- Supprimer le binding ws-auto-uat du catalogue prod_manufacturing, si aucun besoin métier exceptionnel et formellement approuvé ne le justifie.

- Vérifier les autres bindings des catalogues PROD afin d'identifier d'éventuelles expositions similaires.

- Contrôler les privilèges Unity Catalog (USE CATALOG, USE SCHEMA, SELECT, etc.).


> [!IMPORTANT]
> 
> # Conclusion :

**A la phase de pré-audit nous avons constaté que le workspace de recette (ws-auto-uat) possède un binding READ_ONLY vers prod_manufacturing, permettant la lecture de données PII de production en recette:**

- **ws-auto-uat -> prod_manufacturing**.


Ces informations de pré-audit doivent être renseigné manuellement dans l'onglet 09_Registre_Anomalies et présenté aux métiers pour validation.
Si l'anomalie ANO-02 — Binding PROD vers workspace UAT est confirmé,Il faut enregistrer l'information dans ref_anomalies_registre en renseignant simplement anomaly_id, detection_key, impacted_asset, action_owner et status — les champs par défaut (catégorie, sévérité, risque, action type, modèle SQL) remontent automatiquement depuis ref_catalogue_anomalies. Après exécution des requêtes on génère le fichier Excel.

**Risques réglementaires :** Fuite de données de production vers environnement non-prod (RGPD).

**Actions de correction (Action ACT-02):** Supprimer le workspace binding de `prod_manufacturing` sur `ws-auto-uat` et alimenter `uat_manufacturing` via un jeu de données synthétique/anonymisé. 

**Commande SQL:** Workspace Binding UI / API : retirer ws-auto-uat de prod_manufacturing

- Vérifier les éventuels accès indirects via des groupes, des tables partagées ou d'autres mécanismes.

- Conserver une preuve après correction démontrant l'absence du workspace UAT dans les bindings du catalogue PROD.

