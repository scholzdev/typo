# Beispiele für den Typst-Fork

Dieser Ordner zeigt jede sichtbare Neuerung des Typst-Forks (Branch
`fork/roadmap` in `/Users/scholzf/typst`) an einem kleinen Beispiel. Die
Dokumente sind auf Deutsch; jeder Abschnitt zeigt den Quelltext und darunter
das Ergebnis. Öffne die `.typ`-Dateien in Typo oder kompiliere sie mit der
Fork-CLI. `main.typ` ist die Übersicht.

Alle Befehle laufen im Ordner `typst-fork-beispiele`. `typst` meint die
Fork-CLI, gebaut mit den Funktionen `priel`, `sqlite` und `parquet`:

```sh
cd /Users/scholzf/typst
crates/typst-data/priel/cargo.sh /Users/scholzf/priel build --release -p typst-cli --features priel
```

Kompilieren einer Datei:

```sh
typst compile --root . 03-text.typ
```

`vorlage.typ` enthält die gemeinsame Vorlage und die Funktion `zeige`, die
Quelltext und Ergebnis nebeneinander setzt. Die PDFs aller Dateien liegen
neben den Quellen, Export- und Werkzeugergebnisse in `ausgabe/`.

## Benötigte Schriften

Die meisten Beispiele nutzen die mitgelieferten Schriften. Einige brauchen
macOS-Systemschriften: _Hiragino Mincho ProN_ (Ruby, Warichu), _Geeza Pro_
(Kashida), _Chalkduster_ (Synthese) und _Futura_ (Schrift in Formeln).
`werkzeuge/schrift-laden.typ` nutzt _Lora_, die `--download-fonts` lädt.

## Sprache

| Feature | Datei | Anmerkung |
| --- | --- | --- |
| `match`-Ausdrücke (Literale, `\|`-Alternativen, Guards mit `if`, Destrukturierung) | `01-sprache.typ` | Abschnitt 1; ohne Treffer ist das Ergebnis `none` |
| Typmuster in `match`-Armen (`n is int`, `is (int \| float)`, Elemente) | `01-sprache.typ` | Abschnitt 2 |
| Musterwerte (`int \| none` als Wert vom Typ `pattern`) | `01-sprache.typ` | Abschnitt 3 |
| Typhinweise für Parameter und `let` (`x: float`, `x: T = d`, `let n: int = 5`) | `01-sprache.typ` | Abschnitt 4; Fehlermeldungen bei falschem Typ nur als Code-Kommentar |
| `is`-Operator und Vereinigungstypen | `01-sprache.typ` | Abschnitt 5 |
| Eigene Typen mit `type` (Felder, Konstruktor, Methoden, Standard-Show-Regel) | `01-sprache.typ` | Abschnitt 6 |
| Eigene Typen aus einem Modul importieren | `01-sprache.typ`, `01-sprache-modul.typ` | Abschnitt 6.1; das Modul allein ergibt ein leeres Dokument |
| Set- und Get-Regeln für eigene Typen | `01-sprache.typ` | Abschnitt 7 |
| Show-Regeln auf eigenen Typen (`show typ`, `typ.where(...)`) | `01-sprache.typ` | Abschnitt 8 |
| Abfragen, Labels und Zähler für eigene Typen | `01-sprache.typ` | Abschnitt 9 |
| Zur Laufzeit definierte Typen | `01-sprache.typ` | Abschnitt 10 |
| `revoke`- und `unset`-Regeln (auch einzelne Felder) | `01-sprache.typ` | Abschnitt 11 |
| `within`-Selektoren in Show-Regeln | `01-sprache.typ` | Abschnitt 12 |
| `freeze` (auch mit `key:`) | `01-sprache.typ` | Abschnitt 13 |
| Benachbarte Funktionsdefinitionen rufen sich gegenseitig auf | `01-sprache.typ` | Abschnitt 14; der Hinweis „only defined later“ nur als Code-Kommentar |
| `log`, `warn` und Diagnose-Stufe Info | `01-sprache.typ` | Abschnitt 15 |
| CLI-Filter `--logs project\|all\|none` | `01-sprache.typ` | Abschnitt 15, Befehle unten |
| `unset` für eigene Typen (einzelne Felder oder alle) | `01b-sprache-neu.typ` | Abschnitt 1 |
| Muster mit `is` in `if` und `while` (`if v is (a, b)`, `while l is (kopf, ..rest)`, mit `and`) | `01b-sprache-neu.typ` | Abschnitt 2; ein einfacher Name nach `is` ist ein Wert, keine Bindung |
| `try`/`catch` mit Fehler-Dictionary (`message`, `hints`, `errors`) | `01b-sprache-neu.typ` | Abschnitt 3 |
| `??`, `?.` und optionale Typen `T?` | `01b-sprache-neu.typ` | Abschnitt 4 |
| Rückgabetypen mit `->` bei `let`-Funktionen, Funktionstypen wie `int -> bool` | `01b-sprache-neu.typ` | Abschnitt 5 |
| Enums mit `enum` (Varianten, Methoden, `match`, Felder, Set/Unset/Show) | `01b-sprache-neu.typ` | Abschnitt 6 |
| Typen und Enums vor ihrer Deklaration nutzen | `01b-sprache-neu.typ` | Abschnitt 6.2 |

```sh
typst compile --root . 01-sprache.typ               # drei note: und eine Warnung
typst compile --root . --logs none 01-sprache.typ   # nur die Warnung
typst compile --root . --logs all 01-sprache.typ    # auch Meldungen aus Paketen
```

## Layout

| Feature | Datei |
| --- | --- |
| Umflossene Gleitobjekte (`place(float: true, wrap: true)`) | `02-layout.typ`, Abschnitt 1 |
| Initialen (`drop-cap`), auch bei kurzen Absätzen | `02-layout.typ`, Abschnitt 2 |
| Endnoten (`endnote`, `endnotes`, Verweise) | `02-layout.typ`, Abschnitt 3 |
| Verkettete Textrahmen (`chain`, `chain.slot`, verschieden breit) | `02-layout.typ`, Abschnitt 4 |
| `overlay` | `02-layout.typ`, Abschnitt 5 |
| Pfeilspitzen und andere Marken an Linien und Kurven | `02-layout.typ`, Abschnitt 6 |
| Randnotizen (`margin-note`) | `02b-randnotizen.typ` |
| Platzierung relativ zur Seite (`place(scope: "page")`) | `02c-seiten.typ`, Abschnitt 1 |
| `page.this` und `page.next` (Ränder, Spalten, Füllung ohne Seitenumbruch) | `02c-seiten.typ`, Abschnitte 2–3 |
| Grundlinienraster (`page(baseline-grid: ...)`), Initiale im Raster | `02d-grundlinienraster.typ` |

## Text, Schrift und Strukturelemente

| Feature | Datei |
| --- | --- |
| Ruby (`ruby`) | `03-text.typ`, Abschnitt 1 |
| Ruby-Überhang auf Kana (`set ruby(overhang: true)`) | `03-text.typ`, Abschnitt 2 |
| Warichu (`warichu`) | `03-text.typ`, Abschnitt 3 |
| Kashida-Ausgleich (`justification-limits: (kashida: ...)`) | `03-text.typ`, Abschnitt 4 |
| Fett- und Kursivsynthese (`text(synthesis: ...)`) | `03-text.typ`, Abschnitt 5 |
| Aufzählungen fortsetzen (`enum(resume: true)`) | `03-text.typ`, Abschnitt 6 |
| Verweise auf Aufzählungspunkte (`supplement`) | `03-text.typ`, Abschnitt 7 |
| Nummerierung mit geschweiften Klammern, Trenner je Ebene | `03-text.typ`, Abschnitt 8 |
| Formulare (`form.textbox`, `checkbox`, `radio-group`, `choice`, `signature`, `button`) | `03-text.typ`, Abschnitt 9 |
| Warnung bei nicht darstellbaren Zeichen | `03-text.typ`, Abschnitt 10 |

## Mathematik

| Feature | Datei |
| --- | --- |
| `math.multiscripts` | `04-mathe.typ`, Abschnitt 1 |
| `math.choose` | Abschnitt 2 |
| `math.group` | Abschnitt 3 |
| `math.atop` | Abschnitt 4 |
| Zeilennummern (`numbering-mode: "by-line"`/`"by-label"`, `math.equation.line`) | Abschnitt 5 |
| `column-gap` | Abschnitt 6 |
| Relative und anteilige Abstände (`h(50%)`, `h(1fr)`) | Abschnitt 7 |
| `negthin`, `negmed`, `negthick` | Abschnitt 8 |
| `mat(transpose: true)` | Abschnitt 9 |
| `shrink` bei Brüchen und Binomialkoeffizienten | Abschnitt 10 |
| `stroke` bei `frac`, `underline`, `overline` | Abschnitt 11 |
| Beliebiger Inhalt als Akzent | Abschnitt 12 |
| `text-font` und `weight` für Formeln | Abschnitt 13 |
| `argmin`, `argmax`, `sgn`, `span` | Abschnitt 14 |
| Mehrere Argumente in `abs`, `norm`, `floor`, `chevron` usw. | Abschnitt 15 |
| Warnungen: uneinheitliche Leerzeichen, angezeigte statt aufgerufene Funktion | Abschnitt 16 |

## Daten

| Feature | Datei |
| --- | --- |
| `sqlite(pfad, abfrage)` | `05-daten.typ`, Abschnitt 1 |
| `sqlite(..., params: (...))` | Abschnitt 2 |
| `parquet(pfad)` | Abschnitt 3 |
| `priel(...)`, Abfragen in der priel-Pipeline-Sprache | Abschnitt 4 |
| CSV mit typisierten Spalten (über priel `load`) | Abschnitt 5 |

Die Daten in `daten/` erzeugt ein Skript neu (Python 3; für Parquet die
DuckDB-CLI, `brew install duckdb`):

```sh
python3 daten/erzeuge-daten.py
```

## Export

`06-export.typ` ist die Vorlage für alle Exporte, `06b-epub-buch.typ` ein
Bundle mit zwei Kapiteln.

| Feature | Befehl | Ergebnis |
| --- | --- | --- |
| HTML mit Layout-Elementen und Formen als CSS/SVG | `typst compile --root . --features html --format html 06-export.typ ausgabe/06-export.html` | `ausgabe/06-export.html` |
| Ruby, Warichu, Formulare im HTML-Export | `typst compile --root . --features html --format html 03-text.typ ausgabe/03-text.html` | `ausgabe/03-text.html` |
| Verkettete Rahmen im HTML-Export | `typst compile --root . --features html --format html 02-layout.typ ausgabe/02-layout.html` | `ausgabe/02-layout.html` |
| DOCX | `typst compile --root . --features html --format docx 06-export.typ ausgabe/06-export.docx` | `ausgabe/06-export.docx` |
| Markdown | `typst compile --root . --features html --format md 06-export.typ ausgabe/06-export.md` | `ausgabe/06-export.md` |
| EPUB aus einem Bundle | `typst compile --root . --features html,bundle --format epub 06b-epub-buch.typ ausgabe/buch.epub` | `ausgabe/buch.epub` |
| `.xhtml` in XML-Syntax (Bundle-Export in einen Ordner) | `typst compile --root . --features html,bundle --format bundle 06b-epub-buch.typ ausgabe/buch-bundle` | `ausgabe/buch-bundle/kapitel/*.xhtml` |
| PDF/UA-2 | `typst compile --root . --pdf-standard ua-2 06-export.typ ausgabe/06-export-ua2.pdf` | `ausgabe/06-export-ua2.pdf` |
| CMYK über ICC-Ausgabeprofil, Output Intent | `typst compile --root . --output-profile profile/generic-cmyk.icc 06-export.typ ausgabe/06-export-cmyk.pdf` | `ausgabe/06-export-cmyk.pdf` |
| PDF/X-4 | `typst compile --root . --pdf-standard x-4 --output-profile profile/generic-cmyk.icc 06-export.typ ausgabe/06-export-x4.pdf` | `ausgabe/06-export-x4.pdf` |
| Softproof für PNG und SVG | `typst compile --root . --pages 1 --ppi 100 --soft-proof --output-profile profile/generic-cmyk.icc 06-export.typ ausgabe/06-export-softproof.png` | Vergleich mit `ausgabe/06-export-normal.png` |

`profile/generic-cmyk.icc` ist eine Kopie des macOS-Profils
`/System/Library/ColorSync/Profiles/Generic CMYK Profile.icc`. Es liegt nicht im Repository
(Apple-Lizenz); vor den CMYK-Befehlen einmal kopieren:

```sh
mkdir -p profile && cp "/System/Library/ColorSync/Profiles/Generic CMYK Profile.icc" profile/generic-cmyk.icc
```

## Werkzeuge

| Feature | Befehl | Datei |
| --- | --- | --- |
| Formatierer: prüfen | `typst fmt --check werkzeuge/unformatiert.typ` | meldet „not formatted“, Exit-Code 1 |
| Formatierer: Unterschied zeigen | `typst fmt --diff werkzeuge/unformatiert.typ` | |
| Formatierer: Datei formatieren | `typst fmt werkzeuge/formatiert.typ` | `formatiert.typ` ist das formatierte Ergebnis |
| Linter | `typst check --root . --lint werkzeuge/lint.typ` | `werkzeuge/lint.typ` |
| Alle Lint-Regeln auflisten | `typst check --list-lints` | |
| Dokumentation aus Doc-Kommentaren (HTML) | `typst doc --root . werkzeuge/modul.typ ausgabe/modul-doku.html` | `ausgabe/modul-doku.html` |
| Dokumentation als PDF | `typst doc --root . werkzeuge/modul.typ ausgabe/modul-doku.pdf` | `ausgabe/modul-doku.pdf` |
| Beispiele in Doc-Kommentaren testen | `typst doc --root . --test werkzeuge/modul.typ` | |
| Schriften bei Bedarf herunterladen | `typst compile --root . --download-fonts werkzeuge/schrift-laden.typ ausgabe/schrift-laden.pdf` | lädt _Lora_ aus dem Fontsource-Katalog |

`werkzeuge/lint.typ` löst die Regeln `unused-import`, `unused-binding`,
`if-set`, `show-set`, `missing-default-arm`, `latex-command`,
`unknown-font` und `maybe-none` aus und zeigt, wie `// @allow <regel>` einen
Befund unterdrückt: hinter Code in derselben Zeile, allein auf einer Zeile in
der nächsten. Weitere Optionen von `--download-fonts`:
`--font-mirror <url>` und `--font-cache-path <ordner>`.

## Im Editor ausprobieren

Einige Neuerungen sieht man nur im Editor (Typo nutzt den Fork):

- Hover über `sinc` oder `hinweis` aus `werkzeuge/modul.typ` zeigt die
  Doc-Kommentare und die Parametertypen.
- Autovervollständigung für `match`, für `revoke`, für `unset` (auch Feldnamen
  in `unset text(...)`) und für Argumente mit Typhinweis (etwa bei `farbe` in
  `hinweis(farbe: ...)` Werte vom Typ `color`).
- Der Linter läuft im Editor mit: `werkzeuge/lint.typ` zeigt dieselben
  Befunde wie `typst check --lint`.
- Wird eine Variable benutzt, bevor sie definiert ist, weist die
  Fehlermeldung auf die spätere Definition hin.

## Beabsichtigte Meldungen

Beim Kompilieren erscheinen nur diese Meldungen, alle absichtlich:

| Datei | Meldung |
| --- | --- |
| `01-sprache.typ` | drei `note:` von `log` und eine Warnung von `warn` („Bild fehlt, nutze Platzhalter“) |
| `03-text.typ` | `no font could render ...` (fehlende Glyphe) |
| `04-mathe.typ` | `inconsistent spacing next to opening and closing dollar signs` und `the mat function is displayed instead of called` |
| `werkzeuge/lint.typ` | zwei `unknown font family` |
| HTML-, DOCX-, Markdown-Export | `html export is under active development`; bei HTML und Markdown auch `page set rule was ignored during HTML export`; bei `03-text.typ` zusätzlich `signature was ignored`, bei `02-layout.typ` `overlay was ignored` |
| `06b-epub-buch.typ` | normales Kompilieren scheitert mit `cannot access variable asset because the bundle feature is not enabled`; die Datei ist nur für den EPUB- und Bundle-Export gedacht |
| Bundle-/EPUB-Export | `bundle export is experimental` |

## Was hier nicht gezeigt wird

- Zeilenweise Absatzformen, Fixes an Abständen und Platzierung, Tagged-PDF-
  Interna und das einmalige Melden von Introspektionsproblemen ändern das
  Verhalten nur intern oder in Grenzfällen; sie haben kein eigenes Beispiel.
- Fehlerhinweise (Escapen von Operatoren, Kommas und Doppelpunkten in
  Formeln, falsche Typen bei Typhinweisen) erscheinen nur bei Fehlern, die
  ein kompilierendes Beispiel nicht enthalten kann. Die Meldungen zu
  Typhinweisen und zu später definierten Variablen stehen als Kommentar in
  `01-sprache.typ`.
- `typst-bench` und `--fmt` im Testlauf sind Werkzeuge für die Entwicklung
  am Fork selbst.
