#import "vorlage.typ": vorlage, zeige
#show: vorlage.with("Mathematik")

= Mehrfache Indizes (`multiscripts`)

`math.multiscripts` setzt Indizes oben und unten, links und rechts, und
ordnet sie in Spalten an: `&` lässt eine Spalte frei. So entstehen
versetzte Tensorindizes.

#zeige(```typ
$ multiscripts(T, tr: mu & & rho, br: & nu) $
$ multiscripts(R, tr: & sigma, br: mu & & nu) $
$ multiscripts(X, tl: A, bl: Z, tr: c, br: n) $
```)

= Inhalt nach Formelgröße wählen (`choose`)

`math.choose` wählt je nach Formelgröße unterschiedlichen Inhalt, etwa einen
großen Operator mit Grenzen in abgesetzten Formeln und einen kleinen im
Fließtext.

#zeige(```typ
#let op = math.choose(
  $limits(union.big)$,
  inline: $union$,
)
$ op_(i in I) A_i $
Im Fließtext: $op_(i in I) A_i$
```)

= Mehrzeilige Gruppen (`group`)

`math.group` setzt mehrere Zeilen innerhalb einer Formelzeile, etwa für
Fallunterscheidungen oder mehrzeilige Summengrenzen. `align` steuert die
vertikale Lage.

#zeige(```typ
$ f(x) = lr(\{ group(
    x &"falls" x >= 0,
    -x &"sonst",
  )) $
$ sum_(group(0 <= i <= m \ 0 < j < n)) P(i, j) $
$ x = group(a \ b \ c, align: #top)
  = group(a \ b \ c)
  = group(a \ b \ c, align: #bottom) $
```)

= Stapeln ohne Bruchstrich (`atop`)

`math.atop` stapelt zwei Ausdrücke wie ein Bruch, aber ohne Linie, optional
mit Klammern.

#zeige(```typ
$ atop(n, k) quad atop(n, k, delim: "[") quad
  atop(n, k, delim: "{") quad x^atop(1, 2) $
```)

= Zeilennummern in abgesetzten Formeln

Mit `numbering-mode: "by-line"` bekommt jede Zeile einer mehrzeiligen
Formel eine eigene Nummer. Einzelne Zeilen lassen sich mit
`math.equation.line` ohne Nummer setzen oder mit einer eigenen Marke
versehen und referenzieren.

#zeige(```typ
#set math.equation(numbering: "(1)", numbering-mode: "by-line")
#let ohne = math.equation.line(number: none)
#let marke(body) = math.equation.line(number: body)

$ a &= b + c #<erste> \
    &= d #ohne \
    &= e #marke[($*$)] #<stern> $

Der erste Schritt @erste ist die Definition, @stern ist besonders.
```)

Mit `numbering-mode: "by-label"` bekommen nur Zeilen mit Label eine Nummer:

#zeige(```typ
#set math.equation(numbering: "(1a)", numbering-mode: "by-label")
$ E = m c^2 $ <energie>
$ x &= y #<schritt> \
    &= z #<ergebnis> $
$ p = q $
Siehe @energie, @schritt und @ergebnis.
```)

= Spaltenabstand (`column-gap`)

`column-gap` legt den Abstand zwischen Ausrichtungsspalten einer Formel fest.

#zeige(```typ
$ a &= b + c & d &= e \
  x + y &= z & w &= 1 $
#set math.equation(column-gap: 3em)
$ a &= b + c & d &= e \
  x + y &= z & w &= 1 $
```)

= Relative und anteilige Abstände

`h()` in Formeln akzeptiert jetzt auch relative Längen (bezogen auf die
Breite des Containers) und Anteile (`fr`), die den Platz füllen.

#zeige(```typ
#box(width: 4cm, stroke: 0.5pt, $a #h(50%) b$) \
#box(width: 4cm, stroke: 0.5pt, $a #h(100%) b$)

Text $a #h(1fr) b #h(2fr) c$ Text.
```)

= Negative Abstände

`negthin`, `negmed` und `negthick` ziehen Zeichen zusammen, etwa
Integralzeichen.

#zeige(```typ
$ integral integral f quad integral negthin integral f \
  a thick b quad a thick negthick b $
```)

= Matrizen transponieren

`mat(transpose: true)` liest die Einträge spaltenweise statt zeilenweise.

#zeige(```typ
$ mat(1, 2, 3; 4, 5, 6) quad mat(1, 2, 3; 4, 5, 6; transpose: #true) $
```)

= Brüche nicht verkleinern (`shrink`)

Verschachtelte Brüche, Binomialkoeffizienten und `atop` werden normalerweise
kleiner. Mit `shrink: false` behalten die Teile ihre Größe.

#zeige(```typ
$ 1/(1 + 1/(1 + 1/x)) quad
  binom(n, binom(k, 2)) quad binom(n, binom(k, 2), shrink: #false) $
#set math.frac(shrink: false)
$ 1/(1 + 1/(1 + 1/x)) $
```)

= Linienstil bei Bruch, Unter- und Überstrich

`frac`, `underline` und `overline` nehmen jetzt einen `stroke` für Farbe,
Stärke und Strichelung.

#zeige(```typ
$ frac(a, b, stroke: #red) quad frac(a, b, stroke: #2pt) quad
  frac(a, b, stroke: #(paint: blue, dash: "dashed")) quad
  frac(a, b, stroke: #none) $
$ underline(x + y, stroke: #red) quad
  underline(x + y, stroke: #(dash: "dotted")) quad
  overline(z, stroke: #blue) quad overline(z, stroke: #1pt) $
```)

= Beliebiger Inhalt als Akzent

`accent` nimmt jetzt beliebigen Inhalt als Akzent, nicht nur ein
Akzentzeichen.

#zeige(```typ
$ accent(x, #text(red, $arrow$)) quad
  accent(T, script(*)) quad
  accent(=, upright("def")) quad
  accent(f, circle.stroked.small^2) $
```)

= Schrift und Stärke von Formeln

`math.equation(text-font: ...)` legt die Schrift für Text in Formeln fest;
mit `auto` folgt er der umgebenden Textschrift statt der Mathe-Schrift.
Formeln haben sonst immer die normale Stärke, auch in fettem Text;
`weight: auto` lässt sie der Stärke der Umgebung folgen, etwa in
Überschriften.

#zeige(```typ
#set text(font: "Futura")
$ "Gewinn" = sum_i x_i quad "falls" #[Marge] > 0 $
#set math.equation(text-font: auto)
$ "Gewinn" = sum_i x_i quad "falls" #[Marge] > 0 $

#text(weight: "bold")[Fette Zeile: $x^2 = 2$] \
#set math.equation(weight: auto)
#text(weight: "bold")[Mit `weight: auto`: $x^2 = 2$]
```)

= Neue vordefinierte Operatoren

`argmin`, `argmax`, `sgn` und `span` sind jetzt eingebaut und werden aufrecht
gesetzt, `argmin` und `argmax` mit Grenzen darunter.

#zeige(```typ
$ argmin_(x in RR) f(x) quad argmax_(y) g(y) quad
  sgn(x) quad span(v_1, v_2) $
```)

= Mehrere Argumente in Klammerfunktionen

`abs`, `norm`, `floor`, `ceil`, `round` und Klammersymbole wie `chevron`
nehmen mehrere Argumente und trennen sie mit Kommas, wie `lr`.

#zeige(```typ
$ chevron(x, y) quad floor(x, y) quad ceil(x, y) quad
  round(x, y) quad norm(x, 1/2) $
```)

= Neue Warnungen

Der Fork warnt bei typischen Fehlern in Formeln: wenn ein Funktionsname die
Funktion selbst anzeigt, wenn ein Zeichen in keiner Schrift vorkommt, und bei
uneinheitlichen Leerzeichen wie `$x $`. *Die zwei Warnungen beim Kompilieren
dieser Datei stammen von diesem Beispiel und sind beabsichtigt.*

#zeige(```typ
Uneinheitlich: $x $ (Leerzeichen nur rechts). \
Leerzeichen vor der Klammer: $mat (1, 2)$ zeigt die Funktion `mat`.
```)
