// Showcase: die wichtigsten Neuerungen des Typst-Forks auf wenigen Seiten.
// Läuft ohne Imports in Typo (Fork-Engine) oder mit der Fork-CLI:
//   typst compile showcase.typ

#set document(title: "Typst-Fork: Showcase")
#set page(paper: "a4", margin: (left: 2cm, right: 4.5cm, y: 2cm), numbering: "1")
#set text(lang: "de", size: 10.5pt)
#set par(justify: true)
#set heading(numbering: "1.")
#show heading.where(level: 1): set block(above: 1.4em, below: 0.7em)

#align(center, text(20pt, weight: "bold")[Typst-Fork: Showcase])
#align(center, text(fill: luma(100))[Sprache · Layout · Text · Mathe])

= Sprache

== `match` und Typmuster

#let beschreibe(x) = match x {
  0 => "null",
  1 | 2 | 3 => [klein],
  n if type(n) == int and n < 0 => [negativ (#n)],
  (erstes, .., letztes) => [Array von #erstes bis #letztes],
  (name: n, alter: a) => [#n ist #a],
  _ => [*groß*],
}

- #beschreibe(0), #beschreibe(2), #beschreibe(-5), #beschreibe(100)
- #beschreibe((1, 2, 3, 4))
- #beschreibe((name: "Ada", alter: 36))

== Eigene Typen mit `let type`

Ein eigener Typ hat Felder mit Typhinweisen, Methoden und eine eigene
Darstellung. Er ist zugleich Selektor für Show- und Set-Regeln.

#let type punkt(x is int | float, y is int | float) = {
  let laenge(p) = calc.sqrt(p.x * p.x + p.y * p.y)
}
#let a = punkt(3, 4)
Punkt #a hat die Länge #a.laenge(); `a is punkt` ist #(a is punkt).

#let type meldung(inhalt, art is "info" | "fehler": "info") = {
  show: it => box(stroke: 0.5pt, inset: 3pt, radius: 2pt, it.inhalt)
}
#show meldung.where(art: "fehler"): set text(red)

#meldung[Alles in Ordnung.] #meldung(art: "fehler")[Etwas ist schiefgelaufen.]

== `revoke` und `within`

`revoke` hebt Regeln für einen Bereich wieder auf; `within` wählt Elemente
nur innerhalb anderer Elemente.

#show emph: set text(red)
#show strong.within(quote): set text(blue)
_rot_ #[
  #revoke emph
  _hier wieder normal_
] _wieder rot_

*fett, außerhalb* --- #quote[*fett im Zitat* wird blau.]

== `freeze`

Eingefrorener Inhalt lässt sich mehrfach zeigen, zählt aber nur einmal.

#let abb = freeze[
  #figure(rect(width: 2cm, height: 8pt, fill: aqua), caption: [Daten]) <daten>
]
#abb
#abb
Beide zeigen dieselbe Nummer; Verweis: @daten.

= Layout

== Initiale und Randnotizen

#drop-cap[E]s war einmal ein Absatz, der mit einem großen Anfangsbuchstaben
begann.#margin-note(text(size: 0.8em, fill: blue)[Randnotiz neben der
Zeile.]) Der Buchstabe reicht drei Zeilen tief in den Text, und der Text macht
ihm Platz. So sieht eine klassische Initiale aus, ganz ohne Pakete.

== Textumfluss

#place(
  right,
  float: true,
  wrap: true,
  clearance: 8pt,
  rect(width: 3.5cm, height: 2.5cm, fill: aqua)[Gleitobjekt],
)
#lorem(45)

== Pfeile an Linien und Kurven

#stack(
  dir: ltr,
  spacing: 1cm,
  line(length: 3cm, stroke: 1pt, marks: (start: "bar", end: "stealth")),
  curve(
    stroke: 1pt + blue,
    marks: (start: "arrow", end: "stealth"),
    curve.move((0pt, 30pt)),
    curve.cubic(none, (40pt, -15pt), (80pt, 30pt)),
  ),
)

= Text

== Ruby und Warichu

#[
  #set text(font: "Hiragino Mincho ProN", lang: "ja", size: 14pt)
  #ruby[漢字][かんじ]を読む。

  本文の途中に#warichu[二行に分けて小さく組む注記]を入れる。
]

== Aufzählungen fortsetzen und referenzieren

#[
  #set enum(supplement: [Schritt])
  + Ofen vorheizen
  + Form einfetten <fett>

  Während der Ofen heizt, den Teig anrühren.

  #set enum(resume: true)
  + Teig einfüllen
  + 30 Minuten backen

  Nicht vergessen: @fett.
]

= Mathe

== `multiscripts`

$ multiscripts(T, tr: mu & & rho, br: & nu)
  quad multiscripts(upright(U), tl: 235, bl: 92) $

== Zeilennummern und neue Operatoren

#[
  #set math.equation(numbering: "(1)", numbering-mode: "by-line")
  $ x^* &= argmin_(x in RR) f(x) #<opt> \
      s &= sgn(x) $
  Jede Zeile hat ihre eigene Nummer, etwa @opt.
]

== Matrix transponieren

$ mat(1, 2, 3; 4, 5, 6) quad mat(1, 2, 3; 4, 5, 6; transpose: #true) $
