// Absichtlich schlecht formatiert, für `typst fmt`.
#let gruss(name, anrede = "Hallo") = { anrede + ", " + name + "!" }
#let werte = (1, 2, 3, 4)
#set text(size: 11pt, lang: "de")
= Überschrift
#gruss("Welt")   und #werte.map(x => x * 2).sum()
#match werte.len() { 4 => [vier], _ => [andere] }
