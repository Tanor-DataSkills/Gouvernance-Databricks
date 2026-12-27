
## Fiche_initial_registre_anomalie_2026-12-27 00:00:00

Après la phase de pré-audit les conclusions sont enregistrées dans le fichier horodaté **Fiche_initial_registre_anomalie_2026-12-27 00:00:00**


<img width="1889" height="534" alt="image" src="https://github.com/user-attachments/assets/a0024a6a-d905-4a20-9a2e-7d6008dd827c" />

---

Il faut tenir compte de :

### Horodatage double : 
Conserver le timestamp d'extraction dans le nom de fichier et dans une colonne extracted_at_utc (plus le query_id Databricks) pour éviter toute ambiguïté lors d'un audit.

### Lien post-remédiation : 
Rejouer les mêmes requêtes de pré-audit après ACT-01/ACT-02 avec un second horodatage (post_remediation_c01_...) pour prouver la clôture avant de passer status = 'CLOS' dans ref_anomalies_registre.
