<div align="center">

# 🏦 Pipeline Microsoft Fabric : la BCE en direct

### Quatre appels à l'API de la Banque centrale européenne, une salle des taux dans Teams

**Francfort · données réelles · Microsoft Fabric Data Factory**

![Microsoft Fabric](https://img.shields.io/badge/Microsoft%20Fabric-Data%20Factory-117865?style=for-the-badge)
![API BCE](https://img.shields.io/badge/Source-API%20BCE%20en%20direct-0B2545?style=for-the-badge)
![Donn%C3%A9es](https://img.shields.io/badge/Donn%C3%A9es-r%C3%A9elles-2BC08A?style=for-the-badge)
![Guide](https://img.shields.io/badge/Guide-7%20pages-F2A93B?style=for-the-badge)

<img src="docs/images/demo.gif" alt="Démonstration du pipeline PL_Francfort" width="100%">

</div>

---

## 📊 Aperçu

<img src="docs/images/couverture.png" alt="La BCE en direct : taux de dépôt et €STR" width="100%">

Chaque jour, la Banque centrale européenne publie ses taux directeurs, le €STR, les cours de référence de l'euro et la courbe des taux sur une API ouverte, sans compte ni clé. Le pipeline **PL_Francfort** va chercher ces chiffres lui-même, les range dans un lakehouse, calcule le point du jour dans un entrepôt, rafraîchit un modèle sémantique et publie la synthèse dans Microsoft Teams.

**Aucun fichier n'est téléchargé à la main.** Relancez le pipeline demain : les chiffres de la veille arrivent seuls.

---

## 🎯 Résultats clés

| Indicateur | Valeur |
|---|---|
| Appels à l'API de la BCE | **4**, une seule activité Copy data |
| Observations réelles chargées | **6 028** (taux directeurs, €STR, change, courbe) |
| Séries de la BCE | **11** |
| Activités dans le pipeline | **6** |
| Taux de dépôt au 1er décembre 2026 | **2,50 %** |
| Décisions de taux retrouvées par le SQL | **6** : 4 baisses en 2025, 2 hausses en 2026 |
| Écart €STR face au taux de dépôt | **−5,6 points de base** |
| Pente de la courbe 2 ans, 10 ans | **+27,2 points de base** |
| Euro face au dollar depuis janvier 2025 | **1 € = 1,0856 $, soit +5,18 %** |

<img src="docs/diagram/taux_bce.svg" alt="Taux de dépôt de la BCE et €STR" width="80%">

---

## 💼 Impact métier

- **Une salle des marchés en une phrase.** Le trésorier, l'analyste ou le contrôleur de gestion reçoit chaque jour dans Teams le taux de dépôt, la dernière décision, le €STR, la pente de la courbe et le cours de l'euro.
- **Une source officielle, jamais recopiée.** Les chiffres viennent directement de la BCE : pas de tableur intermédiaire, pas d'erreur de saisie.
- **Un pipeline qui s'étend sans être modifié.** Une devise de plus, c'est `+INR` dans une clé ; un indicateur de plus, c'est une ligne dans le paramètre `paniers`.
- **Une configuration séparée du code.** La date de départ et le nom de la salle vivent dans une bibliothèque de variables, partagée par tous les pipelines de l'espace.

---

## 🧭 Synthèse

| Étape | Ce qui se passe |
|---|---|
| **Configurer** | La bibliothèque `VL_Francfort` porte `since` (2025-01-01) et `desk` (Salle des taux de Francfort). |
| **Appeler la BCE** | Un ForEach parcourt le paramètre `paniers` ; à chaque tour, Copy data construit l'URL et appelle l'API en HTTP. |
| **Calculer** | Le Script `Rate desk`, sur l'entrepôt, compare chaque jour à la veille avec `LAG` et écrit tout le message. |
| **Rafraîchir** | Une seconde flèche verte rafraîchit le modèle sémantique `SM_Francfort`, en parallèle. |
| **Prévenir** | Teams publie le point du jour dans le canal Général. |

---

## ⚙️ Le pipeline

<img src="docs/images/pipeline_canvas.png" alt="PL_Francfort : six activités vertes" width="100%">

| Activité | Type | Rôle |
|---|---|---|
| `Each basket` | ForEach | Parcourt le paramètre `paniers`, quatre tours en parallèle |
| `Fetch ECB` | Copy data, source HTTP | Construit l'URL du panier, appelle la BCE, écrit la table du même nom |
| `Refresh endpoint` | Refresh SQL endpoint | Rend les quatre tables visibles au SQL tout de suite |
| `Rate desk` | Script | Taux de dépôt, décisions, €STR, courbe, dollar : une ligne et un message |
| `Refresh desk model` | Actualisation du modèle sémantique | Recadre `SM_Francfort` sur les données du jour |
| `Post rate desk` | Microsoft Teams | Publie le point du jour |

### Les quatre paniers

Le paramètre `paniers` ([config/paniers.json](config/paniers.json)) décrit chaque appel : la table à écrire et la clé de série à demander.

| Table | Clé de série BCE | Contenu |
|---|---|---|
| `taux_bce` | `FM/D.U2.EUR.4F.KR.DFR+MRR_FR+MLFR.LEV` | Taux de dépôt, refinancement, prêt marginal |
| `estr` | `EST/B.EU000A2X2A25.WT` | €STR, le taux au jour le jour entre banques |
| `change` | `EXR/D.USD+GBP+JPY+CHF+CNY.EUR.SP00.A` | Cours de référence de l'euro face à cinq devises |
| `courbe` | `YC/B.U2.EUR.4F.G_N_A.SV_C_YM.SR_2Y+SR_10Y` | Taux à 2 ans et 10 ans des États notés AAA |

### Lire une clé de série en dix secondes

```
EXR / D . USD+GBP+JPY+CHF+CNY . EUR . SP00 . A
 │    │   │                     │     │      └ moyenne
 │    │   │                     │     └ cours au comptant
 │    │   │                     └ contre l'euro
 │    │   └ cinq devises : le + veut dire « ou »
 │    └ quotidien
 └ flux : taux de change
```

Le `+` est l'astuce : une seule requête rapporte cinq séries.

### L'URL construite à chaque tour

```
@concat(item().path, '?format=csvdata&detail=dataonly&startPeriod=', pipeline().libraryVariables.since)
```

---

## 🔗 Lignage

```mermaid
flowchart LR
    API["API BCE<br/>data-api.ecb.europa.eu"] -->|4 appels HTTP| FE["ForEach<br/>Each basket"]
    VL["Bibliothèque<br/>VL_Francfort"] -.->|since, desk| FE
    FE --> LH[("LH_Francfort<br/>taux_bce · estr · change · courbe")]
    LH --> EP["Refresh endpoint"]
    EP --> WH["WH_Francfort<br/>Script Rate desk"]
    WH --> T["Teams<br/>Post rate desk"]
    LH --> SM["SM_Francfort<br/>modèle sémantique"]
```

---

## 🏗️ Architecture

<img src="docs/diagram/architecture.svg" alt="Architecture de PL_Francfort" width="100%">

| Élément Fabric | Nom | Rôle |
|---|---|---|
| Espace de travail | `Fabric_Pipeline_18` | Contient tout le projet |
| Lakehouse | `LH_Francfort` | Les quatre tables chargées depuis l'API |
| Entrepôt | `WH_Francfort` | Moteur SQL du calcul, lit le lakehouse par son nom à trois parties |
| Bibliothèque de variables | `VL_Francfort` | `since` et `desk` |
| Modèle sémantique | `SM_Francfort` | Direct Lake sur les quatre tables |
| Pipeline | `PL_Francfort` | Les six activités |

### Le point du jour dans Teams

<img src="docs/images/teams_message.png" alt="Message Teams Salle des taux" width="85%">

### Vérifié dans l'entrepôt

<img src="docs/images/controle_sql.png" alt="Résultat de controle.sql" width="85%">

[sql/controle.sql](sql/controle.sql) donne une ligne par table, puis les six décisions de taux de dépôt.

---

## 🧰 Stack technique

| Domaine | Outils |
|---|---|
| Orchestration | Microsoft Fabric Data Factory : ForEach, Copy data (HTTP), Refresh SQL endpoint, Script, actualisation du modèle sémantique, Microsoft Teams |
| Configuration | Bibliothèque de variables Fabric, paramètre de pipeline de type tableau |
| Stockage | Lakehouse (tables Delta), entrepôt Fabric |
| Calcul | T-SQL : `LAG`, CTE, `CONCAT`, nom à trois parties |
| Restitution | Modèle sémantique Direct Lake, Microsoft Teams |
| Source | API SDMX de la Banque centrale européenne, format CSV |
| Secours | Notebook PySpark ([notebooks/NB_Francfort_planB.ipynb](notebooks/NB_Francfort_planB.ipynb)) si le connecteur HTTP manque |

---

## 📁 Contenu du dépôt

```
fabric-pipeline-express-18/
├── README.md
├── config/
│   └── paniers.json                 # les quatre paniers de la BCE
├── pipeline/
│   └── expressions.txt              # toutes les valeurs et expressions à coller
├── sql/
│   ├── rate_desk.sql                # le Script du point du jour
│   └── controle.sql                 # la vérification dans l'entrepôt
├── notebooks/
│   └── NB_Francfort_planB.ipynb     # plan B sans connecteur HTTP
└── docs/
    ├── Pipeline_Fabric_Guide_18_public.pdf
    ├── diagram/
    │   ├── architecture.svg
    │   └── taux_bce.svg
    └── images/
        ├── demo.gif
        ├── couverture.png
        ├── pipeline_canvas.png
        ├── teams_message.png
        └── controle_sql.png
```

---

## 🚀 Refaire le projet

1. Ouvrez le guide pas à pas : [docs/Pipeline_Fabric_Guide_18_public.pdf](docs/Pipeline_Fabric_Guide_18_public.pdf), sept pages, environ 30 minutes.
2. Créez `LH_Francfort`, `WH_Francfort` et la bibliothèque `VL_Francfort`.
3. Construisez `PL_Francfort` en collant les valeurs de [pipeline/expressions.txt](pipeline/expressions.txt).
4. Collez [sql/rate_desk.sql](sql/rate_desk.sql) dans le Script, exécutez, puis vérifiez avec [sql/controle.sql](sql/controle.sql).

> Dans l'onglet Variables de bibliothèque du pipeline, la colonne **Nom** doit valoir `since` et `desk` : ce sont ces noms que les expressions appellent.

---

## ✅ Conclusion

Ce projet montre qu'un pipeline Fabric peut partir d'une vraie institution plutôt que d'un fichier préparé : une API publique, une boucle qui construit ses URL, une configuration rangée hors du code, un calcul qui lit les décisions de taux dans les données elles-mêmes, et deux branches qui partent ensemble pour prévenir et rafraîchir.

## 💡 Le mot de la fin

> Construire pour explorer. Explorer pour comprendre. Et apprendre en chemin.

---

## 👤 Auteur

**Abdoul Hamid Diallo** · Microsoft Data & AI Engineer

[![LinkedIn](https://img.shields.io/badge/LinkedIn-Abdoul%20Hamid%20Diallo-0A66C2?style=flat-square)](https://www.linkedin.com/in/abdoul-hamid-diallo-fabric-data-engineer/)
[![GitHub](https://img.shields.io/badge/GitHub-abdoulhamiddiallo-181717?style=flat-square&logo=github)](https://github.com/abdoulhamiddiallo)

**Certifications Microsoft :** AI-102 Azure AI Engineer Associate · DP-100 Azure Data Scientist Associate · DP-600 Fabric Analytics Engineer Associate · DP-700 Fabric Data Engineer Associate · PL-300 Power BI Data Analyst Associate · AI-900 Azure AI Fundamentals · DP-900 Azure Data Fundamentals

<sub>Source des données : Banque centrale européenne, ECB Data Portal (data-api.ecb.europa.eu), données consultées le 2 décembre 2026.</sub>
