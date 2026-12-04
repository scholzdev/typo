#!/usr/bin/env python3
"""Erzeugt die Beispieldaten für 05-daten.typ.

Schreibt umsatz.csv und laden.sqlite mit der Python-Standardbibliothek und
wandelt die CSV-Datei mit dem duckdb-Kommandozeilenprogramm in
umsatz.parquet um (`brew install duckdb`).
"""

import csv
import sqlite3
import subprocess
from pathlib import Path

HIER = Path(__file__).resolve().parent

UMSATZ = [
    # datum, stadt, produkt, menge, betrag, bio
    ("2026-01-12", "Berlin", "Brezel", 120, 96.00, True),
    ("2026-01-12", "Hamburg", "Franzbrötchen", 80, 152.00, False),
    ("2026-01-13", "München", "Brezel", 200, 170.00, True),
    ("2026-01-13", "Köln", "Berliner", 60, 75.00, False),
    ("2026-01-14", "Berlin", "Berliner", 90, 112.50, False),
    ("2026-01-14", "Hamburg", "Brezel", 40, 34.00, True),
    ("2026-01-15", "München", "Franzbrötchen", 30, 60.00, False),
    ("2026-01-15", "Köln", "Brezel", 110, 93.50, True),
]

LAEDEN = [
    ("Berlin", "Kastanienallee 12", 1998),
    ("Hamburg", "Ottenser Hauptstraße 3", 2005),
    ("München", "Viktualienmarkt 7", 1987),
    ("Köln", "Ehrenstraße 40", 2012),
]


def schreibe_csv(pfad: Path) -> None:
    with pfad.open("w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["datum", "stadt", "produkt", "menge", "betrag", "bio"])
        for datum, stadt, produkt, menge, betrag, bio in UMSATZ:
            w.writerow([datum, stadt, produkt, menge, f"{betrag:.2f}", str(bio).lower()])


def schreibe_sqlite(pfad: Path) -> None:
    pfad.unlink(missing_ok=True)
    con = sqlite3.connect(pfad)
    con.execute("create table laden (stadt text primary key, adresse text, seit integer)")
    con.execute(
        "create table umsatz (datum text, stadt text, produkt text, "
        "menge integer, betrag real, bio integer)"
    )
    con.executemany("insert into laden values (?, ?, ?)", LAEDEN)
    con.executemany("insert into umsatz values (?, ?, ?, ?, ?, ?)", UMSATZ)
    con.commit()
    con.close()


def schreibe_parquet(csv_pfad: Path, pfad: Path) -> None:
    pfad.unlink(missing_ok=True)
    sql = (
        f"copy (select * from read_csv('{csv_pfad}', dateformat='%Y-%m-%d')) "
        f"to '{pfad}' (format parquet)"
    )
    subprocess.run(["duckdb", "-c", sql], check=True)


if __name__ == "__main__":
    schreibe_csv(HIER / "umsatz.csv")
    schreibe_sqlite(HIER / "laden.sqlite")
    schreibe_parquet(HIER / "umsatz.csv", HIER / "umsatz.parquet")
    print("umsatz.csv, laden.sqlite und umsatz.parquet geschrieben")
