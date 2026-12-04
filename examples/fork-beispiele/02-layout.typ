#import "vorlage.typ": vorlage, zeige
#show: vorlage.with("Layout")

Weitere Layout-Beispiele mit eigener Seiteneinstellung stehen in
`02b-randnotizen.typ` (Randnotizen), `02c-seiten.typ` (`page.this`,
`page.next`, `place(scope: "page")`) und `02d-grundlinienraster.typ`
(Grundlinienraster).

= Umflossene Gleitobjekte

Mit `place(float: true, wrap: true)` fließt der Text um ein Gleitobjekt
herum, statt darüber oder darunter weiterzulaufen. `clearance` legt den
Abstand zwischen Objekt und Text fest.

#zeige(rahmen: false, ```typ
#set par(justify: true)
#lorem(25)

#place(
  right,
  float: true,
  wrap: true,
  clearance: 8pt,
  rect(width: 4cm, height: 3cm, fill: aqua)[Gleitobjekt],
)
#lorem(90)
```)

= Initiale (`drop-cap`)

`drop-cap` setzt einen großen Anfangsbuchstaben, der mehrere Zeilen tief in
den Absatz reicht. Die Zeilen daneben werden eingerückt. Ist der Absatz
kürzer als die Initiale, weicht auch der nächste Absatz noch aus.

#zeige(```typ
#set par(justify: true)
#drop-cap[E]s war einmal ein Absatz, der mit einem großen
Anfangsbuchstaben begann. Der Buchstabe reicht drei Zeilen
tief in den Text, und der Text macht ihm Platz. So sieht
eine klassische Initiale aus.

#show drop-cap: set text(fill: eastern, weight: "bold")
#drop-cap(lines: 2)[K]urzer Absatz.

Dieser zweite Absatz fließt noch um den Rest der Initiale
herum, weil der erste zu kurz war.
```)

= Endnoten

`endnote` setzt wie eine Fußnote eine hochgestellte Nummer. Der Inhalt
erscheint aber gesammelt dort, wo `endnotes()` steht, etwa am Kapitelende.
Nummer und Eintrag sind in beide Richtungen verlinkt.

#zeige(```typ
Knödel sind beliebt.#endnote[Vor allem in Bayern.]
Es gibt sie in vielen Formen.#endnote[Die meisten sind rund.] <form>
Mehr dazu in Note @form.

#endnotes()
```)

= Verkettete Textbereiche (`chain`)

`chain` hält Inhalt, der nicht an Ort und Stelle erscheint. Er füllt
nacheinander die Bereiche `chain.slot`, wie verkettete Textrahmen in einem
DTP-Programm. Die Bereiche dürfen unterschiedlich breit sein; der Absatz wird
dann für jede Breite neu umbrochen.

#zeige(```typ
#set par(justify: true)
#chain("geschichte")[
  *Eine Geschichte.* #lorem(38)
]

#grid(
  columns: (6cm, 1fr),
  gutter: 1cm,
  block(stroke: 0.5pt, chain.slot("geschichte", width: 6cm, height: 3cm)),
  block(stroke: 0.5pt, chain.slot("geschichte", width: 3.5cm, height: 4cm)),
)
```)

= Ebenen übereinander (`overlay`)

`overlay` legt Inhalte übereinander in denselben Bereich. Anders als bei
`place` tragen alle Ebenen zur Größe bei; spätere Ebenen liegen oben.

#zeige(```typ
#overlay(
  rect(width: 5cm, height: 2.5cm, fill: aqua),
  align(center + horizon)[Mittig],
  place(bottom + right, dx: -4pt, dy: -4pt,
    circle(radius: 6pt, fill: red)),
)
#overlay(
  square(size: 1cm, fill: green),
  pad(left: 0.4cm, top: 0.4cm, square(size: 1cm, fill: blue)),
)
```)

= Pfeilspitzen und Markierungen

Linien und Kurven bekommen mit `marks` Markierungen an Anfang und Ende:
`"arrow"`, `"stealth"`, `"triangle"`, `"bar"` und `"circle"`, auch skaliert.
Auf Kurven folgen die Spitzen der Krümmung.

#zeige(```typ
#stack(
  spacing: 10pt,
  ..("arrow", "stealth", "triangle", "bar", "circle").map(art =>
    line(length: 4cm, stroke: 1pt, marks: (start: art, end: art))),
  line(length: 4cm, marks: (end: (kind: "stealth", scale: 200%))),
)

#curve(
  stroke: 1pt + blue,
  marks: (start: "arrow", end: "stealth"),
  curve.move((0pt, 40pt)),
  curve.cubic(none, (40pt, -20pt), (80pt, 40pt)),
)
```)
