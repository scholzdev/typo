#import "vorlage.typ": vorlage, zeige
#show: vorlage.with("Sprache und Scripting")

Dieses Dokument zeigt die Spracherweiterungen des Forks: `match`, Typhinweise,
`is`, eigene Typen, `revoke`, `within`, `freeze`, sich gegenseitig aufrufende
Funktionen sowie `log` und `warn`. Die Abschnitte zu `log` und `warn` erzeugen
absichtlich Diagnosen (eine Info und eine Warnung).

= `match`-Ausdrücke

`match` vergleicht einen Wert der Reihe nach mit Mustern und wertet den ersten
passenden Arm aus. Muster können Literale, Alternativen mit `|`, Bedingungen
mit `if` und Destrukturierung von Arrays und Dictionaries sein. Passt kein Arm,
ist das Ergebnis `none`.

#zeige(```typ
#let beschreibe(x) = match x {
  0 => "null",
  1 | 2 | 3 => [klein],
  n if n < 0 => [negativ (#n)],
  _ => [*groß*],
}

#beschreibe(0), #beschreibe(2), #beschreibe(-5), #beschreibe(100)

#let form(x) = match x {
  () => "leer",
  (a,) => [eins: #a],
  (erstes, .., letztes) => [von #erstes bis #letztes],
  (name: n, alter: a) => [#n ist #a],
  _ => "etwas anderes",
}

#form(()) \
#form((7,)) \
#form((1, 2, 3, 4)) \
#form((name: "Ada", alter: 36)) \
#form(5)

Kein Treffer: #repr(match 5 { 1 => "eins" })
```)

= Typmuster in `match`-Armen

Ein Arm kann mit `name is typ` prüfen, welchen Typ der Wert hat, und ihn
gleichzeitig binden. Eine Vereinigung muss dabei in Klammern stehen:
`is (int | float)`. Auch Elemente wie `heading` sind als Typ erlaubt. Der Test
ist exakt, es wird nichts umgewandelt.

#zeige(```typ
#let art(x) = match x {
  n is int if n > 100 => [große Ganzzahl #n],
  n is int => [Ganzzahl #n],
  z is (float | ratio) => [Zahl #z],
  s is str => [Text "#s"],
  h is heading => [Überschrift der Ebene #h.level],
  _ is none => [nichts],
  _ => [etwas anderes],
}

- #art(5)
- #art(500)
- #art(1.5)
- #art(50%)
- #art("hallo")
- #art(heading(level: 2)[Titel])
- #art(none)
- #art((1, 2))
```)

= Musterwerte

Der Operator `|` zwischen Typen oder Werten erzeugt einen eigenen Wert vom Typ
`pattern`. Musterwerte kann man in Variablen speichern und später in
Typhinweisen, mit `is` oder in `match` verwenden. Vereinigungen werden flach
zusammengeführt. Bestehen alle Teile aus Selektoren, entsteht stattdessen ein
Selektor.

#zeige(```typ
#let zahl = int | float
#let seite = "links" | "rechts" | auto

- `type(zahl)` ergibt #type(zahl)
- `repr(seite)` ergibt #raw(repr(seite))
- Flach: #raw(repr((int | none) | (str | auto)))
- Nur Selektoren: #raw(repr(heading | strong))
- `"links" is seite` ergibt #("links" is seite)
- `2.5 is zahl` ergibt #(2.5 is zahl)
```)

= Typhinweise für Parameter und `let`

Parameter und `let`-Bindungen können nach einem Doppelpunkt einen Typ
angeben. Ein Parameter mit Typ ist benannt und wird mit Namen übergeben:
`titel: str` verlangt `titel: ..`, `notiz: str?` darf fehlen und ist dann
`none`, und `groesse: length = 8pt` hat einen Standardwert. Ein `_` vor dem
Namen macht einen Parameter positionell, wie `_ x: float`; mit Namen übergeben
darf man ihn trotzdem. Parameter ohne Typ sind ebenfalls positionell. Beim Aufruf wird der Wert so
umgewandelt, wie es eingebaute Funktionen tun (aus `5` wird bei `float` zum
Beispiel `5.0`). Passt der Wert nicht, bricht die Übersetzung mit einem Fehler
an der Aufrufstelle ab. Standardwerte werden schon bei der Definition
geprüft.

#zeige(```typ
#let plakette(_ inhalt: content, farbe: color | none = none,
              groesse: length = 8pt) = box(
  fill: farbe, inset: 3pt, text(size: groesse, inhalt),
)

#plakette[Neu] #plakette("Text", farbe: aqua) #plakette(farbe: yellow, groesse: 12pt)[Groß]

#let als-float(_ x: float) = x
#let wert: float = 1

`als-float(5)` ergibt #repr(als-float(5)) vom Typ #type(als-float(5)), \
`wert` ist #repr(wert) vom Typ #type(wert).

#let gruss(_ name: str, titel: str?) = [#titel #name]
#gruss("Ada") / #gruss("Ada", titel: "Dr.") / #gruss(name: "Alan")

#let summe(..zahlen: int) = zahlen.pos().sum()
Summe: #summe(1, 2, 3)
```)

Ein falscher Typ ist ein Fehler. Diese Zeilen sind deshalb nur als Code
gezeigt; der Kommentar gibt die Meldung des Compilers wieder:

```typ
#plakette("Text", groesse: 2)
// error: expected length, found integer
// hint: a length needs a unit - did you mean 2pt?

#let n: int = "a"
// error: expected integer, found string

#let f(_ x: "links" | "rechts") = x
#f("oben")
// error: expected "links" or "rechts"
```

= Der `is`-Operator und Vereinigungstypen

`wert is muster` prüft, ob ein Wert zu einem Typ, einem Literal, einem
Element, einem Label oder einer Vereinigung mit `|` passt. Anders als ein
Typhinweis wandelt `is` nichts um: `5 is float` ist `false`. Mit `is not` wird
die Prüfung verneint.

#zeige(```typ
#table(
  columns: 2,
  [*Ausdruck*], [*Ergebnis*],
  `5 is int`, [#(5 is int)],
  `5 is float`, [#(5 is float)],
  `5 is int | none`, [#(5 is int | none)],
  `none is int | none`, [#(none is int | none)],
  `"a" is not int | none`, [#("a" is not int | none)],
  `"links" is "links" | "rechts"`, [#("links" is "links" | "rechts")],
  `heading[A] is heading`, [#(heading[A] is heading)],
  `heading(level: 2)[A] is heading.where(level: 2)`,
    [#(heading(level: 2)[A] is heading.where(level: 2))],
  `strong[A] is heading | strong`, [#(strong[A] is heading | strong)],
  `[#strong[A]<x>] is <x>`, [#([#strong[A]<x>] is <x>)],
)
```)

= Eigene Typen mit `type`

`type name(felder)` definiert einen neuen Typ. Der Name ist zugleich der
Konstruktor; Felder können Typhinweise und Standardwerte haben. Der optionale
Rumpf in geschweiften Klammern darf Bindungen (sie werden zu Methoden und
Konstanten des Typs) und eine Standard-Show-Regel enthalten. Ohne Show-Regel erscheint eine
Instanz als ihre Darstellung, etwa `punkt(x: 3, y: 4)`.

#zeige(```typ
#type punkt(_ x: int | float, _ y: int | float) {
  let ursprung = punkt(0, 0)
  let plus(a, b) = punkt(a.x + b.x, a.y + b.y)
  let laenge(p) = calc.sqrt(p.x * p.x + p.y * p.y)
}

#let a = punkt(3, 4)
- Instanz ohne Show-Regel: #a
- Felder: `a.x` = #a.x, `a.fields()` = #repr(a.fields())
- `type(a) == punkt`: #(type(a) == punkt), `a is punkt`: #(a is punkt)
- Methode: `a.laenge()` = #a.laenge()
- Konstante und Methode des Typs: #a.plus(punkt.ursprung), #punkt.plus(a, a)
```)

Eine Show-Regel ohne Selektor im Rumpf ist die Standard-Show-Regel. Sie
bestimmt, wie eine Instanz im Dokument aussieht:

#zeige(```typ
#type plakette(inhalt, farbe: color = aqua) {
  show: it => box(fill: it.farbe, inset: 3pt, radius: 2pt, it.inhalt)
}
#plakette[A] #plakette(farbe: yellow)[B]
```)

Ein Feld vom falschen Typ wird wie bei Funktionen abgelehnt, etwa
`punkt(1, "a")` mit `error: expected integer or float, found string`.

== Eigene Typen aus einem Modul

Typen lassen sich wie Funktionen importieren. Das Modul
`01-sprache-modul.typ` definiert `punkt` mit der Konstanten `ursprung` und
exportiert `start = punkt.ursprung`:

```typ
#import "01-sprache-modul.typ": punkt, start
#start, #(start is punkt), #(start == punkt.ursprung),
#punkt(6, 8).abstand()
```

#import "01-sprache-modul.typ": punkt, start
#block(stroke: 0.5pt + luma(180), inset: 8pt, width: 100%)[
  #start, #(start is punkt), #(start == punkt.ursprung),
  #punkt(6, 8).abstand()
]

= Set- und Get-Regeln für eigene Typen

Benannte Felder mit Standardwert (auch `T?`) lassen sich mit `set`
voreinstellen, wie bei eingebauten Elementen. Mit `context` liest man den
aktuell gültigen Wert zurück (Get-Regel), etwa `hinweis.art`. Die
Standard-Show-Regel sieht die gesetzten Werte.

#zeige(```typ
#type hinweis(inhalt, art: "info" | "warnung" = "info") {
  show: it => block(
    fill: if it.art == "info" { aqua.lighten(60%) } else { orange.lighten(50%) },
    inset: 5pt, width: 100%, [*#it.art:* #it.inhalt],
  )
}

#hinweis[Standardwert.]
#context [Aktuell gilt `art` = #hinweis.art.]

#set hinweis(art: "warnung")
#hinweis[Nach `set hinweis(art: "warnung")`.]
#context [Aktuell gilt `art` = #hinweis.art.]

#[
  #set hinweis(art: "info")
  #hinweis[Lokal wieder zurückgesetzt.]
]
#hinweis[Außerhalb des Blocks wieder Warnung.]
```)

Ohne `context` ist `hinweis.art` ein Fehler: `can only be used when context
is known`. Ein unpassender Wert in `set hinweis(art: "tipp")` wird mit
`expected "info" or "warnung"` abgelehnt.

= Show-Regeln auf eigenen Typen

Ein eigener Typ ist ein Selektor: `show punkt: ...` ersetzt seine
Standard-Show-Regel, und `typ.where(feld: wert)` wählt nur passende
Instanzen. Show-Set-Regeln wirken ebenfalls.

#zeige(```typ
#type meldung(inhalt, art: "info" | "fehler" = "info") {
  show: it => box(stroke: 0.5pt, inset: 3pt, it.inhalt)
}

#meldung[Standarddarstellung.]

#show meldung.where(art: "fehler"): set text(red)
#meldung(art: "fehler")[Fehler sind jetzt rot.]

#show meldung: it => [(#it)]
#meldung[Umschlossen von einer Show-Regel, die die Standardregel einbettet.]

#show meldung.where(art: "info"): it => emph(it.inhalt)
#meldung[Info ersetzt durch kursiven Text.]
```)

= Abfragen und Zähler für eigene Typen

Instanzen eigener Typen nehmen an der Introspektion teil: `query` findet sie
(auch gefiltert mit `where`), Labels funktionieren, und `counter(typ)` zählt
die Instanzen.

#zeige(```typ
#type aufgabe(inhalt, punkte: int = 1) {
  show: it => block[
    *Aufgabe #context counter(aufgabe).display()* (#it.punkte P.): #it.inhalt
  ]
}

#aufgabe[Addiere.]
#aufgabe(punkte: 3)[Multipliziere.] <schwer>
#aufgabe(punkte: 2)[Dividiere.]

#context [
  Anzahl: #query(aufgabe).len(),
  Summe der Punkte: #query(aufgabe).map(a => a.punkte).sum(),
  mit 3 Punkten: #query(aufgabe.where(punkte: 3)).len(), \
  Die Aufgabe mit Label `<schwer>` hat #query(<schwer>).first().punkte Punkte,
  der Zähler steht am Ende auf #counter(aufgabe).final().first().
]
```)

= Zur Laufzeit definierte Typen

Typen sind normale Werte, die erst beim Auswerten entstehen. Eine
`type`-Deklaration in einer Funktion liefert bei jedem Aufruf einen Typ.
Gleiche Deklaration mit gleichen eingefangenen Werten ergibt denselben Typ,
andere eingefangene Werte einen anderen.

#zeige(```typ
#let mache-typ(standard) = {
  type wert(x = standard) {
    show: it => [wert(#it.x)]
  }
  wert
}

#let a = mache-typ(1)
#let b = mache-typ(2)

- `a()` ergibt #a(), `b()` ergibt #b()
- `mache-typ(1) == mache-typ(1)`: #(mache-typ(1) == mache-typ(1))
- `a == b`: #(a == b)
- `type(a)`: #type(a), `a() is a`: #(a() is a), `a() is b`: #(a() is b)
```)

= `revoke`- und `unset`-Regeln

`revoke selektor` hebt Show-Regeln für passende Elemente im restlichen
Bereich auf, `unset element` setzt alle Set-Regeln für dieses Element auf
die Standardwerte zurück, `unset element(feld, ...)` nur die genannten Felder.
Eingebaute Darstellungen bleiben erhalten, und Regeln nach dem `revoke` oder
`unset` wirken wieder.

#zeige(```typ
#show emph: set text(red)
#show raw: it => box(stroke: 1pt, inset: 2pt, it)
_rot_ und `umrahmt`
#[
  #revoke emph
  #revoke raw
  _wieder normal kursiv_ und `ohne Rahmen` (nur in diesem Block)
]
_wieder rot_ und `wieder umrahmt`

#set text(size: 14pt, fill: blue)
Groß und blau.

#[
  #unset text(fill)
  Wieder schwarz, aber noch groß.
]

#[
  #unset text
  Zurück auf die Standardwerte von `text` (auch die Größe der Vorlage).
]

#show underline: set text(red)
#show link: revoke underline
#underline[rot unterstrichen] und
#link("https://typst.app")[#underline[im Link normal]]
```)

= `within`-Selektoren in Show-Regeln

`selektor.within(vorfahr)` wählt nur Elemente, die innerhalb eines anderen
Elements oder eines Labels stehen. Elementfunktionen haben die Kurzform
`raw.within(figure)`. Auch über spätere Layoutschritte hinweg (Blöcke,
Gitterzellen) gilt der Inhalt als „innerhalb“.

#zeige(```typ
#show strong.within(figure): set text(red)
#show emph.within(<besonders>): set text(green)
#show selector(regex("\d+")).within(quote): set text(blue)

*Fett* außerhalb, _kursiv_ außerhalb, 42 außerhalb.

#figure(
  block(stroke: 0.5pt, inset: 4pt)[*Fett* im Block der Abbildung],
  caption: [*Fett* in der Bildunterschrift],
)

#block[_Kursiv_ im markierten Block.] <besonders>

#quote[Das Zitat hat 3 Zahlen: 1, 2, 3.]
```)

= `freeze`: Inhalt wiederholen, ohne neu zu zählen

`freeze(inhalt)` lässt sich mehrfach platzieren, zählt aber nur einmal:
Abbildungen, Überschriften, Zähler, Zustände und Labels sehen nur das erste
Vorkommen. Die Wiederholungen zeigen dieselben Nummern. Mit `key:` werden
unterschiedliche Inhalte als Fassungen desselben eingefrorenen Inhalts
behandelt, etwa schrittweise aufgebaute Folien: Elemente, die in allen
Fassungen gleich sind (hier die Abbildung), zählen nur einmal.

#zeige(```typ
#let ergebnis = freeze[
  #figure(rect(width: 2cm, height: 8pt, fill: aqua), caption: [Daten]) <daten>
]

#ergebnis
Dieselbe Abbildung noch einmal, mit derselben Nummer:
#ergebnis
#figure(rect(width: 1cm, height: 8pt), caption: [Die nächste Abbildung])
Verweis: @daten.

#let s = state("schritte", 0)
#let schritt = freeze[#s.update(n => n + 1) Stand: #context s.get().]
#schritt #schritt #schritt
Endstand: #context s.final() (nur einmal gezählt).

#let folie(schritt) = freeze(key: "plan")[
  #figure(rect(width: 1cm, height: 6pt), caption: [Plan])
  Folie, Schritt #schritt: #range(schritt).map(i => [Punkt #(i + 1)]).join(", ")
]
#folie(1)
#folie(2)
#figure(rect(width: 1cm, height: 6pt), caption: [Nach den Folien])
```)

= Benachbarte Funktionsdefinitionen rufen sich gegenseitig auf

Funktionsdefinitionen, die direkt aufeinander folgen, bilden eine Gruppe und
dürfen sich gegenseitig aufrufen, auch wenn die aufgerufene Funktion erst
später definiert ist. Leerzeilen und Kommentare unterbrechen die Gruppe nicht.

#zeige(```typ
#let ist-gerade(n) = if n == 0 { true } else { ist-ungerade(n - 1) }
#let ist-ungerade(n) = if n == 0 { false } else { ist-gerade(n - 1) }

#let zuerst() = danach()

// Ein Kommentar unterbricht die Gruppe nicht.
#let danach() = [aus `danach` geholt]

`ist-gerade(10)` = #ist-gerade(10), `ist-ungerade(7)` = #ist-ungerade(7), \
`zuerst()` = #zuerst()
```)

Steht eine andere Anweisung dazwischen, endet die Gruppe. Der Fehler nennt
dann die Zeile, in der die Variable später definiert wird, und erklärt die
Regel. Weil das ein Fehler ist, steht es hier nur als Code:

```typ
#let gerade(n) = if n == 0 { true } else { ungerade(n - 1) }
#let x = 1
#let ungerade(n) = if n == 0 { false } else { gerade(n - 1) }
#gerade(1)
// error: unknown variable `ungerade`
// hint: `ungerade` is only defined later, on line 3
// hint: function definitions that directly follow each other can call each other
```

= `log`, `warn` und die Info-Diagnose

`log(..werte)` gibt eine Diagnose mit der neuen Stufe _Info_ aus (im Terminal
als `note:`), `warn(..werte)` eine Warnung. Beide liefern `none` und erscheinen
also nicht im Dokument. Texte werden direkt ausgegeben, andere Werte mit
`repr`, durch Kommas getrennt. Gleiche Meldungen von derselben Stelle erscheinen
nur einmal.

Das folgende Beispiel erzeugt absichtlich drei Info-Meldungen und eine
Warnung. Es steht direkt im Dokument (nicht in `eval`), damit die Meldungen im
Editor auf genau diese Zeilen zeigen. Sichtbar sind sie nur in der
Diagnoseausgabe von Editor oder Kommandozeile.

```typ
#log("prüfe Layout")
#log("Breite", 2pt, (1, "a"))
#for i in range(3) { log("immer gleich") }
#warn("Bild fehlt, nutze Platzhalter")
```

#log("prüfe Layout")
#log("Breite", 2pt, (1, "a"))
#for i in range(3) { log("immer gleich") }
#warn("Bild fehlt, nutze Platzhalter")

Ausgabe von `typst compile` (gekürzt):

```
note: prüfe Layout
note: Breite, 2pt, (1, "a")
note: immer gleich
warning: Bild fehlt, nutze Platzhalter
```

Auf der Kommandozeile bestimmt `--logs`, wessen `log`-Meldungen erscheinen:
`project` (Standard: nur das eigene Projekt, keine Pakete), `all` (auch
Pakete) oder `none` (keine). Warnungen erscheinen immer.

```sh
typst compile --logs none 01-sprache.typ
```
