// Gemeinsame Vorlage für alle Beispieldokumente.

// `seite` ergänzt oder überschreibt die Seiteneinstellungen.
#let vorlage(titel, seite = (:), body) = {
  set document(title: titel)
  set page(paper: "a4", margin: 2cm, numbering: "1", ..seite)
  set text(lang: "de", size: 10.5pt)
  set heading(numbering: "1.")
  show heading.where(level: 1): set block(above: 1.6em, below: 0.8em)
  show raw.where(block: true): set text(size: 8.5pt)
  align(center, text(17pt, weight: "bold", titel))
  v(0.5em)
  body
}

// Zeigt den Quelltext und darunter das Ergebnis.
// `rahmen: false` setzt das Ergebnis direkt in den Seitenfluss, für
// Funktionen, die nur dort erlaubt sind (z. B. `page.this`).
#let zeige(code, rahmen = true, scope = (:)) = {
  block(
    width: 100%,
    fill: luma(245),
    stroke: (left: 2pt + luma(180)),
    inset: 8pt,
    breakable: true,
    code,
  )
  let ergebnis = eval(code.text, mode: "markup", scope: scope)
  if rahmen {
    block(
      width: 100%,
      stroke: 0.5pt + luma(180),
      inset: 8pt,
      breakable: true,
      ergebnis,
    )
  } else {
    ergebnis
  }
}
