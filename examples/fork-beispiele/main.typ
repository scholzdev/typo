#import "vorlage.typ": vorlage
#show: vorlage.with("Beispiele für den Typst-Fork")

Dieser Ordner zeigt jede sichtbare Neuerung des Forks (Branch
`fork/roadmap`) an einem kleinen Beispiel. Jede Datei behandelt einen
Bereich; jeder Abschnitt zeigt erst den Quelltext und darunter das Ergebnis.
Öffne die Dateien in Typo oder kompiliere sie mit der Fork-CLI im Ordner
`typst-fork-beispiele`:

```sh
typst compile --root . 03-text.typ
```

Die Befehle für Exporte und Werkzeuge stehen in `README.md` und in den
Dateien selbst. Fertige Ergebnisse liegen in `ausgabe/`.

#let bereich(datei, inhalt) = (raw(datei), inhalt)

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  inset: 6pt,
  table.header[*Datei*][*Inhalt*],
  ..bereich("01-sprache.typ")[
    `match`, Typmuster, Musterwerte, Typhinweise, `is`, eigene Typen mit
    `type` (mit Set-, Get- und Show-Regeln, Abfragen, Import aus
    `01-sprache-modul.typ`), Typen zur Laufzeit, `revoke`, `unset`,
    `within`, `freeze`, sich gegenseitig aufrufende Funktionen, `log`/`warn`/Info
  ],
  ..bereich("01b-sprache-neu.typ")[
    `unset` für eigene Typen, Muster mit `is` in `if`/`while`,
    `try`/`catch`, `??`, `?.`, optionale Typen `T?`, Rückgabe- und
    Funktionstypen, Enums mit `enum`
  ],
  ..bereich("02-layout.typ")[
    Umflossene Gleitobjekte, Initialen (`drop-cap`), Endnoten, verkettete
    Textrahmen (`chain`), `overlay`, Pfeilspitzen an Linien und Kurven
  ],
  ..bereich("02b-randnotizen.typ")[Randnotizen (`margin-note`)],
  ..bereich("02c-seiten.typ")[
    Platzierung auf der Seite (`place(scope: "page")`), `page.this` und
    `page.next`
  ],
  ..bereich("02d-grundlinienraster.typ")[
    Grundlinienraster (`baseline-grid`) mit Initiale im Raster
  ],
  ..bereich("03-text.typ")[
    Ruby und Ruby-Überhang, Warichu, Kashida, Schriftsynthese, Aufzählungen
    fortsetzen und referenzieren, Nummerierung mit `{…}`, Formulare,
    Warnung bei fehlenden Glyphen
  ],
  ..bereich("04-mathe.typ")[
    `multiscripts`, `choose`, `group`, `atop`, Zeilennummern, `column-gap`,
    relative Abstände, negative Abstände, `transpose`, `shrink`, `stroke`,
    Inhalt als Akzent, Schrift und Stärke, neue Operatoren, mehrere
    Argumente in Klammerfunktionen, neue Warnungen
  ],
  ..bereich("05-daten.typ")[
    `sqlite` (mit Parametern), `parquet`, `priel`-Abfragen, CSV mit
    typisierten Spalten; Daten in `daten/`
  ],
  ..bereich("06-export.typ")[
    HTML mit Layout-Elementen, DOCX, Markdown, EPUB, PDF/UA-2, CMYK mit
    Ausgabeprofil, PDF/X-4, Softproof
  ],
  ..bereich("06b-epub-buch.typ")[Bundle mit zwei Kapiteln für EPUB und `.xhtml`],
  ..bereich("werkzeuge/")[
    `typst fmt` (`unformatiert.typ`, `formatiert.typ`), Linter
    (`lint.typ`), `typst doc` (`modul.typ`), Schriften herunterladen
    (`schrift-laden.typ`)
  ],
)
