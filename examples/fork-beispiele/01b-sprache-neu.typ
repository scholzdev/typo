#import "vorlage.typ": vorlage, zeige
#show: vorlage.with("Sprache: none, Fehler, Rückgabetypen und Enums")

Dieses Dokument zeigt die neueren Spracherweiterungen des Forks: `unset` für
eigene Typen, Muster mit `is` in `if` und `while`, `try`/`catch`, die
Operatoren `??` und `?.`, optionale Typen `T?`, Rückgabe- und Funktionstypen
und Enums mit `enum`.

= `unset` für eigene Typen

`unset` setzt Felder eines eigenen Typs wieder auf ihre Voreinstellung zurück,
einzeln oder alle auf einmal. Es gilt bis zum Ende des Blocks.

#zeige(```typ
#type meldung(inhalt, art: "info" | "fehler" = "info") {
  show: it => box(stroke: 0.5pt, inset: 3pt, [#it.art: #it.inhalt])
}
#set meldung(art: "fehler")
#meldung[A]
#[
  #unset meldung(art)
  #meldung[B]
]
#meldung[C]
```)

= Muster mit `is` in `if` und `while`

`wert is muster` prüft ein Muster wie ein `match`-Arm und ergibt einen
Wahrheitswert. Als Bedingung von `if` oder `while` gibt es die Namen aus dem
Muster im Then-Block oder im Schleifenrumpf. Nur in Klammern entstehen neue
Namen; ein einfacher Name nach `is` ist ein Wert, etwa ein Typ. Nach `and`
sind die Namen schon bekannt. Ein typisiertes Teilmuster wie `m is str` passt
nicht auf `none`.

#zeige(```typ
#let paar = (1, 2)
#if paar is (a, b) [#a und #b] else [kein Paar]

#let wert = "x"
#if wert is int [Zahl #wert] else [keine Zahl]

#let autor = (name: "Ada", mail: none)
#if autor is (name: n, ..) [Name: #n] \
#if autor is (mail: m is str, ..) [Mail: #m] else [keine Mail]

#let punkt = (3, -1)
#if punkt is (x, y) and x > 0 [rechts, auf Höhe #y]

#let liste = (1, 2, 3)
#while liste is (kopf, ..rest) {
  liste = rest
  [#kopf ]
}
```)

= `try` und `catch`

`try` wertet einen Block aus. Gibt es einen Fehler, gilt der `catch`-Block.
`catch e` bindet den Fehler als Dictionary mit `message`, `hints` und
`errors`.

#zeige(```typ
#let n = try { int("zwölf") } catch { 0 }
#n

#try { assert(1 > 2, message: "eins ist nicht größer") } catch e [
  Fehler: #e.message
]
```)

= `??`, `?.` und `T?`

`a ?? b` ist `b`, wenn `a` none ist, sonst `a`. `b` wird nur bei Bedarf
ausgewertet. Mit `?.` bricht eine Kette bei `none` ab und ergibt `none`, auch
bei einem fehlenden Schlüssel im Dictionary. `T?` heißt `T | none`. Die
Lint-Regel `maybe-none` meldet Zugriffe auf solche Werte ohne Prüfung (siehe
`werkzeuge/lint.typ`).

#zeige(```typ
#let config = (titel: none, autor: (name: "Ada"))

#(config.titel ?? "Ohne Titel") \
#config?.autor?.name \
#(config?.verlag?.ort ?? "kein Verlag") \
#repr(config?.verlag?.ort.len())

#let farbe(f: color? = none) = f ?? black
#repr(farbe()) und #repr(farbe(f: red)) \
#(5 is int?) #(none is int?) #("a" is int?)
```)

= Rückgabe- und Funktionstypen

Funktionen, die mit `let` definiert sind, können ihren Rückgabetyp nach `->`
angeben. Der Typ wird beim Zurückgeben geprüft. Ein Funktionstyp wie
`int -> bool` oder `(int, str) -> bool` steht überall, wo ein Typ erwartet
wird: nach `:`, nach `is` und nach `->`. Er prüft die Zahl der Parameter und
ihre angegebenen Typen.

#zeige(```typ
#let umfang(_ b: length, _ h: length) -> length = 2 * (b + h)
#let vorzeichen(_ x: int) -> str? = if x > 0 { "positiv" } else if x < 0 { "negativ" }

#(umfang(2cm, 1cm).cm()) cm \
#repr(vorzeichen(3)) #repr(vorzeichen(0))

#let falsch() -> int = "drei"
#try { falsch() } catch e [Fehler: #e.message]

#let anwenden(_ f: int -> int, _ x: int) -> int = f(x)
#let positiv: int -> bool = x => x > 0
#anwenden(x => x * 2, 3) #positiv(-1) \
#(calc.abs is int -> int) #(((a, b) => a) is int -> int)
```)

= Enums mit `enum`

Ein Enum hat eine feste Liste von Varianten. Varianten ohne Felder sind
einfache Werte. Methoden stehen im Block, und `match` kann Varianten direkt
als Muster nennen. Fehlt ein Arm, nennt der Fehler die fehlenden Varianten.

#zeige(```typ
#enum art(info, warnung, fehler) {
  let farbe(a) = match a {
    art.info => blue,
    art.warnung => orange,
    art.fehler => red,
  }
}

#for a in art.variants() [
  #text(fill: a.farbe())[#a.name] #h(1em)
]

#(art.fehler is art) #(art.info == art.info) #(art.info == art.fehler)

#try { match art.fehler { art.info => 1 } } catch e [
  #e.message: #e.hints.join()
]
```)

== Varianten mit Feldern

Varianten mit Feldern verhalten sich wie eigene Typen mit `type`. Sie haben Felder mit
Typen und Voreinstellungen und lassen sich mit `set`, `unset` und `show`
gestalten. `match` zerlegt sie.

#zeige(```typ
#enum form(kreis(_ r: length), rechteck(_ b: length, h: length = 1cm), leer) {
  let breite(f) = match f {
    form.kreis(r) => 2 * r,
    form.rechteck(b, ..) => b,
    form.leer => 0pt,
  }
  show: it => box(stroke: 0.5pt, inset: 2pt)[#it.func()]
}

#form.kreis(2pt).breite() / #form.rechteck(3pt, h: 1pt).breite() /
#form.leer.breite() / #(form.kreis(1pt) is form)

#show form.kreis: set text(blue)
#form.kreis(1pt) #form.rechteck(1pt)
```)

== Enum-Felder in eigenen Typen

Typen und Enums gelten im ganzen Block, auch vor ihrer Deklaration. Hier nutzt
`notiz` das Enum `art`, das erst danach folgt.

#zeige(```typ
#type notiz(inhalt, art: art = art.info) {
  show: it => [#it.art.name: #it.inhalt]
}
#enum art(info, fehler)
#show notiz.where(art: art.fehler): set text(red)

#notiz[A] \
#set notiz(art: art.fehler)
#notiz[B] \
#unset notiz(art)
#notiz[C]
```)
