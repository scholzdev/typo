#import "vorlage.typ": vorlage, zeige
#show: vorlage.with("Daten laden")

Die Beispieldaten liegen in `daten/`: eine Umsatztabelle als CSV- und
Parquet-Datei und eine SQLite-Datenbank mit Läden und Umsätzen. Das Skript
`daten/erzeuge-daten.py` erzeugt alle drei Dateien neu.

#let tabelle(zeilen, spalten) = table(
  columns: spalten.len(),
  stroke: 0.5pt + luma(180),
  table.header(..spalten.map(s => strong(s))),
  ..zeilen.map(z => spalten.map(s => {
    let wert = z.at(s)
    if type(wert) == datetime { wert.display("[day].[month].[year]") }
    else if type(wert) == bool { if wert [ja] else [nein] }
    else { str(wert) }
  })).flatten(),
)

= SQLite-Abfragen (`sqlite`)

`sqlite(pfad, abfrage)` führt eine lesende SQL-Abfrage auf einer
SQLite-Datei aus und liefert ein Array von Dictionaries, eines je Zeile.
Ganzzahlen, Gleitkommazahlen und Text behalten ihren Typ. Schreibende
Befehle wie `INSERT` schlagen fehl.

#zeige(scope: (tabelle: tabelle), ```typ
#let laeden = sqlite(
  "daten/laden.sqlite",
  "select stadt, adresse, seit from laden order by seit",
)
#tabelle(laeden, ("stadt", "adresse", "seit"))
```)

= SQLite mit gebundenen Parametern

`params` übergibt Werte für die `?`-Platzhalter der Abfrage, in dieser
Reihenfolge. Das erspart das Quoten und verhindert, dass Werte als SQL
gelesen werden.

#zeige(scope: (tabelle: tabelle), ```typ
#let stadt = "Berlin"
#let min = 100
#let zeilen = sqlite(
  "daten/laden.sqlite",
  "select datum, produkt, betrag from umsatz
   where stadt = ? and betrag >= ? order by datum",
  params: (stadt, min),
)
Umsätze in #stadt ab #min €:
#tabelle(zeilen, ("datum", "produkt", "betrag"))
```)

= Parquet-Dateien (`parquet`)

`parquet(pfad)` liest alle Zeilen einer Apache-Parquet-Datei. Datumsspalten
werden zu `datetime`, Wahrheitswerte zu `bool`, Zahlen behalten ihren Typ.

#zeige(scope: (tabelle: tabelle), ```typ
#let umsatz = parquet("daten/umsatz.parquet")
#tabelle(umsatz.slice(0, 4), ("datum", "stadt", "produkt", "betrag", "bio"))
Typen der ersten Zeile: #umsatz.first().values().map(v => repr(type(v))).join(", ")
```)

= Abfragen in der priel-Pipeline-Sprache (`priel`)

`priel` führt ein Programm in der Pipeline-Sprache der Analyse-Engine priel
aus: Dateien laden, dann Stufe für Stufe filtern, gruppieren, sortieren. Das
Ergebnis der letzten Abfrage kommt als Array von Dictionaries zurück. Pfade
in `load` beziehen sich auf das Projektverzeichnis, wenn sie mit `/`
beginnen.

#zeige(scope: (tabelle: tabelle), ````typ
#let je-produkt = priel(```
  load "/daten/umsatz.parquet"
  filter menge >= 50
  group produkt (summe = sum(betrag), verkaeufe = count())
  sort -summe
```)
#tabelle(je-produkt, ("produkt", "summe", "verkaeufe"))
````)

= CSV mit typisierten Spalten

Lädt priel eine CSV-Datei, erkennt es Trennzeichen, Kopfzeile und den Typ
jeder Spalte: Ganzzahlen, Gleitkommazahlen, Wahrheitswerte und Datumsangaben
kommen typisiert an, nicht als Text wie bei `csv()`.

#zeige(scope: (tabelle: tabelle), ````typ
#let bio = priel(```
  load "/daten/umsatz.csv"
  filter bio
  select datum, stadt, menge, betrag
```)
#tabelle(bio, ("datum", "stadt", "menge", "betrag"))
Typen: #bio.first().values().map(v => repr(type(v))).join(", ") \
Zum Vergleich `csv()`: #csv("/daten/umsatz.csv").at(1).map(v => repr(type(v))).join(", ")
````)
