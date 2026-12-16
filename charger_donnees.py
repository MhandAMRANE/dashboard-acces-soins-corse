"""
Étape 1 du pipeline : charger les fichiers bruts dans DuckDB
============================================================
Ce script ne NETTOIE rien : il copie chaque fichier tel quel dans une table
du schéma "raw" de la base DuckDB. Le nettoyage sera fait ensuite par dbt.

Lancer depuis la racine du projet :  python charger_donnees.py
"""
import re
import unicodedata
from pathlib import Path

import duckdb
import pandas as pd

RAW = Path("data/raw")
BASE = Path("data/sante_corse.duckdb")   # le fichier de la base de données


def nom_simple(nom):
    """'Numéro FINESS ET' -> 'numero_finess_et' : sans accents, espaces ni majuscules.
    On ne change pas le CONTENU des colonnes, seulement leurs NOMS,
    pour pouvoir les écrire facilement en SQL."""
    nom = unicodedata.normalize("NFKD", str(nom)).encode("ascii", "ignore").decode()
    nom = re.sub(r"[^a-zA-Z0-9]+", "_", nom).strip("_").lower()
    return nom


# Chaque fichier brut -> le nom de sa table dans le schéma "raw"
FICHIERS = {
    "population":     lambda: pd.read_excel(RAW / "population_corse.xlsx", dtype=str),
    "carreaux":       lambda: pd.read_csv(RAW / "carreaux_1km_corse.csv", sep=";", dtype=str),
    "professionnels": lambda: pd.read_excel(RAW / "professionnels_sante.xlsx", dtype=str),
    "etablissements": lambda: pd.read_excel(RAW / "etablissements_sanitaire.xlsx",
                                            sheet_name="Feuil1", dtype=str),
    "demographie":    lambda: pd.read_excel(RAW / "demographie_professionnels_sante.xlsx", dtype=str),
}

con = duckdb.connect(str(BASE))
con.execute("create schema if not exists raw")

for table, lire in FICHIERS.items():
    df = lire()
    df.columns = [nom_simple(c) for c in df.columns]
    # "create or replace" : si on relance le script, la table est remplacée
    con.execute(f"create or replace table raw.{table} as select * from df")
    print(f"raw.{table:<15} {len(df):>5} lignes, {len(df.columns):>2} colonnes")

con.close()
print(f"\nTerminé : base {BASE}")