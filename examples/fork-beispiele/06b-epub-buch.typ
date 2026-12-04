// Ein Bundle mit zwei Kapiteln, als EPUB exportierbar:
//
//   typst compile --root . --features html,bundle --format epub \
//     06b-epub-buch.typ ausgabe/buch.epub
//
// Titel, Autor, Datum und Sprache des E-Books kommen aus diesen Regeln.
#set document(
  title: [Kleines Beispielbuch],
  author: "Beispiel",
  date: datetime(year: 2026, month: 12, day: 4),
)
#set text(lang: "de")

#asset("stil.css", "p { line-height: 1.5 }")

#document("kapitel/eins.xhtml", title: [Erstes Kapitel])[
  = Erstes Kapitel
  Ein Bundle besteht aus mehreren Dokumenten. Jedes `.xhtml`-Dokument wird
  ein Kapitel des E-Books, das Inhaltsverzeichnis entsteht aus den
  Überschriften.

  == Ein Unterabschnitt
  Mit Formel: $a^2 + b^2 = c^2$.
]

#document("kapitel/zwei.xhtml", title: [Zweites Kapitel])[
  = Zweites Kapitel
  Alle anderen Dateien, wie das Stylesheet `stil.css`, werden Ressourcen.
]
