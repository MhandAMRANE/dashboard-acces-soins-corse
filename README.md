# Accès aux soins en Corse — Dashboard Power BI

> **En Corse, les soins sont loin des personnes âgées, et le vieillissement des médecins va aggraver la situation.**

Projet réalisé dans le cadre du Master Data Engineering (Université de Corse), module *Acquisition de données et visualisation*.
L'objectif : construire une base de données à partir de données publiques brutes, puis un dashboard interactif qui **défend un message** avec des graphiques.

![Dashboard](images/dashboard.png)

---

## Les chiffres clés

| Indicateur | Valeur |
|---|---|
| Médecins généralistes en Corse (2025) | **577** |
| Part des généralistes de 60 ans et plus | **24 % en 2012 → 43 % en 2025** |
| Part des 65 ans et plus dans les communes **sans** généraliste | **29 %** |
| Part des 65 ans et plus dans les communes **avec** généraliste | **23 %** |

**Lecture :** les personnes âgées, qui ont le plus besoin de soins, vivent plus souvent dans des communes sans médecin, et près d'un généraliste sur deux approche de la retraite.

---

## Démarche

Le projet suit une architecture **ELT** (Extract, Load, Transform), en deux versions :

- **Version 1 — pandas** (`nettoyage.py`) : un script Python nettoie les 5 fichiers et écrit des CSV propres.
- **Version 2 — dbt** (`charger_donnees.py` + `sante_corse/`) : les fichiers bruts sont chargés dans une base DuckDB, puis nettoyés en SQL avec dbt, et **testés automatiquement**. Elle produit exactement les mêmes CSV : le dashboard Power BI n'a pas changé.

```
Fichiers bruts (Excel / CSV)
        │  charger_donnees.py — Python : chargement sans modification
        ▼
Base DuckDB — couche raw (5 tables brutes)
        │  dbt run
        ▼
staging (5 vues nettoyées)  →  marts (5 tables finales, exportées en CSV)
        │  dbt test — 19 tests automatiques
        ▼
Power BI — modèle de données, mesures DAX, dashboard
```

### 1. Nettoyage des données

Les mêmes corrections sont faites dans les deux versions : en pandas dans `nettoyage.py`, et en SQL dans les modèles `sante_corse/models/staging/`.

| Fichier | Problème | Correction |
|---|---|---|
| Démographie | Faute de frappe (« Othoponistes ») | Libellé unifié |
| Démographie | Valeurs « ND » : colonne lue comme du texte | Cases vides, colonne numérique |
| Démographie | Une colonne par année (format large) | Format long : `annee` + `effectif` |
| Démographie | Ligne de total mêlée aux tranches d'âge | Colonne `est_total` (évite les doubles comptes) |
| Démographie | Code département différent des autres fichiers | Colonne `dep_code` = 2A / 2B |
| Carreaux INSEE | Carreaux à cheval sur 2 communes : codes collés (`2A008,2A228`), 553 codes au lieu de 360 | Un seul code par carreau, puis somme par commune |
| Professionnels | 26 colonnes, pas d'identifiant | 8 colonnes utiles + `id_professionnel` |
| Établissements | ~80 catégories, illisibles dans un graphique | Regroupées en 6 familles |
| Tous | Coordonnées GPS dans une seule colonne texte | Séparées en `latitude` / `longitude` |

### 2. Pipeline dbt (version 2)

| Couche | Contenu | Matérialisation |
|---|---|---|
| `raw` | Les 5 fichiers bruts, chargés tels quels par `charger_donnees.py` | tables DuckDB |
| `staging` | Un modèle SQL par source : types, codes, coordonnées, corrections | vues |
| `marts` | Les 5 tables finales lues par Power BI (`communes`, `age_par_commune`, `professionnels`, `etablissements`, `demographie`) | fichiers CSV (`external`) |

**19 tests dbt** vérifient les données à chaque exécution :
- clés uniques et non vides (`unique`, `not_null`) ;
- valeurs autorisées (`dep_code` = 2A / 2B, 6 familles d'établissements) ;
- relations valides : chaque `code_commune` existe dans `communes` (`relationships`) ;
- une règle métier : dans chaque commune, les 65 ans et plus ne dépassent pas la population.

### 3. Modèle de données

![Modèle de données](images/modele.png)

- **`communes`** est la table centrale, reliée aux professionnels, aux établissements et à la population âgée par `code_commune`.
- **`departements`** (2 lignes) relie la démographie médicale, disponible seulement par département. Elle évite une relation « plusieurs à plusieurs ».
- Les filtres vont dans un seul sens (du côté « 1 » vers le côté « plusieurs ») : un clic sur une commune n'affiche jamais les chiffres d'un département comme s'ils étaient ceux de la commune.

Le dictionnaire de données complet est dans [`docs/base_donnees.pdf`](docs/base_donnees.pdf), et la présentation du projet dans [`docs/presentation.pdf`](docs/presentation.pdf).

### 4. Mesures DAX

```dax
Generalistes =
CALCULATE(
    SUM(demographie[effectif]),
    demographie[specialites] = "01-Médecine générale",
    demographie[est_total] = TRUE()
)

% Generalistes 60+ = DIVIDE([Generalistes 60+], [Generalistes])

% Habitants 65+ = DIVIDE(SUM(age_par_commune[pop65p]), SUM(age_par_commune[pop]))

Communes avec generaliste =
CALCULATE(
    DISTINCTCOUNT(professionnels[code_commune]),
    professionnels[profession] = "Médecin généraliste"
)
```

Une colonne calculée `Acces generaliste` classe chaque commune en « Avec généraliste » / « Sans généraliste » ; elle sert à colorer la carte et le graphique de comparaison.

### 5. Dashboard

| Graphique | Ce qu'il prouve |
|---|---|
| Carte de la Corse (bulles = personnes de 65 ans et plus, couleur = présence d'un généraliste) | Les personnes âgées de l'intérieur vivent loin des médecins |
| Barres « avec / sans généraliste » | Les communes sans médecin ont une population plus âgée (29 % contre 23 %) |
| Courbe 2012 → 2025 | La part des généralistes de 60 ans et plus a presque doublé |
| Répartition par âge en 2025 | Beaucoup de départs à la retraite à venir |
| Filtre département | Toute la page passe en Corse-du-Sud ou Haute-Corse |

![Filtre Corse-du-Sud](images/filtre_corse_du_sud.png)

---

## Limites des données

- **Liste des professionnels incomplète** (229 généralistes listés contre 577 recensés) : elle sert à **localiser** l'offre, pas à la compter. Les effectifs viennent des statistiques démographiques.
- **Secret statistique INSEE** : les carreaux peu peuplés ont des valeurs arrondies. L'analyse se fait par commune, où l'écart reste inférieur à 1 %.
- **Démographie médicale disponible par département seulement**, pas par commune.

---

## Outils

- **Python 3** — pandas, openpyxl (chargement et nettoyage)
- **DuckDB** — base de données analytique, en un seul fichier
- **dbt** (dbt-duckdb) — transformations SQL, tests, documentation
- **Power BI Desktop** — Power Query, modélisation, DAX, visualisation
- **Git / GitHub**, **VS Code**, **LaTeX** (documentation de la base)

## Structure du dépôt

```
├── charger_donnees.py          # version 2 : chargement des fichiers bruts dans DuckDB
├── sante_corse/                # version 2 : projet dbt
│   ├── models/staging/         #   nettoyage, une vue par source
│   ├── models/marts/           #   tables finales + tests (schema.yml)
│   └── tests/                  #   test métier personnalisé
├── nettoyage.py                # version 1 : nettoyage en pandas
├── dashboard_acces_soins.pbix  # le dashboard Power BI
├── docs/                       # présentation et description de la base (PDF)
└── images/                     # captures du dashboard
```

## Lancer le projet

Les données sources ne sont pas publiées dans ce dépôt (données fournies dans le cadre du cours ; le fichier des professionnels contient des données nominatives). Placer les 5 fichiers sources dans `data/raw/`, puis :

```bash
pip install -r requirements.txt

# Version 2 (dbt)
python charger_donnees.py      # charge les fichiers bruts dans data/sante_corse.duckdb
cd sante_corse
dbt build                      # construit staging + marts et lance les 19 tests

# ou Version 1 (pandas)
python nettoyage.py
```

Les fichiers propres sont écrits dans `data/clean/`. Ouvrir ensuite `dashboard_acces_soins.pbix` dans Power BI Desktop et cliquer sur **Actualiser**.

> dbt lit sa connexion dans `~/.dbt/profiles.yml` : profil `sante_corse`, `type: duckdb`, `path: ../data/sante_corse.duckdb`.

---

**Auteur :** M'hand Amrane — Master Data Engineering, Université de Corse
[GitHub](https://github.com/MhandAMRANE)