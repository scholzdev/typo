Export

Dieses Dokument ist die Vorlage für alle Exportformate des Forks. Die Befehle stehen in jedem Abschnitt; sie laufen im Ordner `typst-fork-beispiele` und schreiben nach `ausgabe/`. Alle Ergebnisse liegen dort bereits.

## 1. Ein bisschen Inhalt

Eine Tabelle, eine Form, eine gedrehte Box, ein Raster und eine CMYK-Farbe, damit die Exporte etwas zu tun haben.

```typ
#table(
  columns: 3,
  table.header[*Format*][*Option*][*Grundlage*],
  [DOCX], [`--format docx`], [HTML-Export],
  [Markdown], [`--format md`], [HTML-Export],
  [EPUB], [`--format epub`], [Bundle-Export],
)

#grid(
  columns: 3, gutter: 1em, align: horizon,
  rect(fill: cmyk(0%, 60%, 100%, 0%), inset: 8pt)[CMYK-Orange],
  rotate(-8deg, box(stroke: 1pt + blue, inset: 6pt)[gedreht]),
  circle(radius: 0.8cm, fill: aqua),
)
```

| **Format** | **Option** | **Grundlage** |
| --- | --- | --- |
| DOCX | `--format docx` | HTML-Export |
| Markdown | `--format md` | HTML-Export |
| EPUB | `--format epub` | Bundle-Export |

CMYK-Orange

gedreht

![](06-export-assets/image1.svg)

## 2. HTML-Export von Layout-Elementen

Layout-Elemente und Formen gingen im HTML-Export bisher mit einer Warnung verloren. Jetzt werden sie zu CSS: `grid` wird ein CSS-Grid, `stack` eine Flexbox, `rotate`, `scale` und `move` CSS-Transformationen, Formen mit Inhalt gestaltete Boxen und Formen ohne Inhalt Inline-SVG. Der HTML-Export braucht `--features html`.

```sh
typst compile --root . --features html --format html 06-export.typ ausgabe/06-export.html
```

Dokumente mit der Endung `.xhtml` schreibt Typst in XML-Syntax. Das gilt für Dokumente in einem Bundle (siehe `06b-epub-buch.typ`); der Bundle-Export legt sie als Dateien in einen Ordner:

```sh
typst compile --root . --features html,bundle --format bundle 06b-epub-buch.typ ausgabe/buch-bundle
```

## 3. DOCX und Markdown

DOCX und Markdown bauen auf dem HTML-Export auf: Überschriften, Absätze, Listen, Tabellen, Hervorhebungen und Links werden in das Zielformat übertragen. Seitenformate des Dokuments übernimmt DOCX als Seiteneinstellung.

```sh
typst compile --root . --features html --format docx 06-export.typ ausgabe/06-export.docx
typst compile --root . --features html --format md 06-export.typ ausgabe/06-export.md
```

## 4. EPUB aus einem Bundle

Ein Bundle besteht aus mehreren Dokumenten und Dateien. Der EPUB-Export macht daraus ein E-Book: jedes `.xhtml`-Dokument wird ein Kapitel, Titel, Autor und Sprache kommen aus den `set`-Regeln oben in der Datei. Das Beispiel steht in `06b-epub-buch.typ`.

```sh
typst compile --root . --features html,bundle --format epub 06b-epub-buch.typ ausgabe/buch.epub
```

## 5. PDF/UA-2 (barrierefrei)

PDF/UA-2 ist der aktuelle Standard für barrierefreie PDFs. Typst prüft dabei unter anderem, dass das Dokument einen Titel und eine Sprache hat.

```sh
typst compile --root . --pdf-standard ua-2 06-export.typ ausgabe/06-export-ua2.pdf
```

## 6. CMYK und Ausgabeprofil

Mit einem ICC-Ausgabeprofil wandelt Typst alle Farben beim PDF-Export über dieses Profil in CMYK um und schreibt das Profil als *Output Intent* ins PDF. Das Profil kann im Dokument stehen (`set pdf(output-profile: read("profile/generic-cmyk.icc", encoding: none))`) oder auf der Kommandozeile. `profile/generic-cmyk.icc` ist eine Kopie des macOS-Systemprofils *Generic CMYK Profile*.

```sh
typst compile --root . --output-profile profile/generic-cmyk.icc 06-export.typ ausgabe/06-export-cmyk.pdf
```

## 7. PDF/X-4 (Druckvorstufe)

PDF/X-4 ist der Standard für druckfertige PDFs. Er braucht ein Ausgabeprofil; Links werden weggelassen.

```sh
typst compile --root . --pdf-standard x-4 --output-profile profile/generic-cmyk.icc 06-export.typ ausgabe/06-export-x4.pdf
```

## 8. Softproof

`--soft-proof` simuliert beim PNG- und SVG-Export die Farben des Druckgeräts: jede Farbe wird über das Ausgabeprofil nach CMYK und zurück umgerechnet. Leuchtende RGB-Farben wie das Aqua des Kreises werden dabei sichtbar matter.

```sh
typst compile --root . --pages 1 --ppi 100 06-export.typ ausgabe/06-export-normal.png
typst compile --root . --pages 1 --ppi 100 --soft-proof --output-profile profile/generic-cmyk.icc 06-export.typ ausgabe/06-export-softproof.png
```
