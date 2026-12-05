// Hilfsmodul für 01-sprache.typ: ein eigener Typ, den ein anderes Dokument
// importiert. Diese Datei allein ergibt ein leeres Dokument.

#type punkt(_ x: int | float, _ y: int | float) {
  let ursprung = punkt(0, 0)
  let abstand(p) = calc.sqrt(p.x * p.x + p.y * p.y)
}

#let start = punkt.ursprung
