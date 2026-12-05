// Diese Datei enthält absichtlich Muster, die der Linter meldet:
//   typst check --lint werkzeuge/lint.typ
#import "../01-sprache-modul.typ": punkt

#let unbenutzt = 42

#let wichtig = true
#if wichtig {
  [Wichtiger Text]
  set text(red)
}

#show heading: it => {
  set text(blue)
  it
}

#let wert = 3
#match wert {
  1 => [eins],
  2 => [zwei],
}

// LaTeX-Name in Mathe; die Funktion wird nie aufgerufen, damit die
// Datei trotzdem kompiliert.
#let _nie() = $a cdot b$

#text(font: "Gibt Es Nicht Sans")[Text]

// Ein Kommentar unterdrückt einen Befund in dieser Zeile:
#text(font: "Auch Nicht Sans")[Text] // @allow unknown-font

// Ein Wert vom Typ `str?` kann `none` sein; `.len()` braucht eine Prüfung:
#let laenge(name: str? = none) = name.len()
#let laenge-geprueft(name: str? = none) = if name != none { name.len() } else { 0 }
#laenge(name: "Ada") #laenge-geprueft()

// Allein auf einer Zeile gilt der Kommentar für die nächste Zeile:
// @allow maybe-none
#let laenge-erlaubt(name: str? = none) = name.len()
#laenge-erlaubt(name: "Ada")
