#import "vorlage.typ": vorlage, zeige
#show: vorlage.with("Sprache: none, Fehler, Rückgabetypen und Enums")

Dieses Dokument zeigt die neueren Spracherweiterungen des Forks: `unset` für
eigene Typen, `if let` und `while let`, `try`/`catch`, die Operatoren `??`
und `?.`, optionale Typen `T?`, Rückgabetypen und Enums mit `let enum`.

= `unset` für eigene Typen

`unset` setzt Felder eines eigenen Typs wieder auf ihre Voreinstellung zurück,
einzeln oder alle auf einmal. Es gilt bis zum Ende des Blocks.

#zeige(```typ
#let type meldung(inhalt, art is "info" | "fehler": "info") = {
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

= `if let` und `while let`

`if let` prüft ein Muster wie ein `match`-Arm. Passt es, gibt es die
Bindungen im Then-Block. Ein einfacher Name passt nicht auf `none`. Die
Kurzform `if let a.b` bindet direkt `b`.

#zeige(```typ
#let paar = (1, 2)
#if let (a, b) = paar [#a und #b] else [kein Paar]

#let wert = "x"
#if let n is int = wert [Zahl #n] else [keine Zahl]

#let autor = (name: "Ada", mail: none)
#if let autor.name [Name: #name] \
#if let autor.mail [Mail: #mail] else [keine Mail]

#let liste = (1, 2, 3)
#while let (kopf, ..rest) = liste {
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
bei einem fehlenden Schlüssel im Dictionary. `T?` heißt `T | none`.

#zeige(```typ
#let config = (titel: none, autor: (name: "Ada"))

#(config.titel ?? "Ohne Titel") \
#config?.autor?.name \
#(config?.verlag?.ort ?? "kein Verlag") \
#repr(config?.verlag?.ort.len())

#let farbe(f is color?: none) = f ?? black
#repr(farbe()) und #repr(farbe(f: red)) \
#(5 is int?) #(none is int?) #("a" is int?)
```)

= Rückgabetypen

Funktionen, die mit `let` definiert sind, können ihren Rückgabetyp nach `->`
angeben. Der Typ wird beim Zurückgeben geprüft.

#zeige(```typ
#let umfang(b is length, h is length) -> length = 2 * (b + h)
#let vorzeichen(x is int) -> str? = if x > 0 { "positiv" } else if x < 0 { "negativ" }

#(umfang(2cm, 1cm).cm()) cm \
#repr(vorzeichen(3)) #repr(vorzeichen(0))

#let falsch() -> int = "drei"
#try { falsch() } catch e [Fehler: #e.message]
```)

= Enums mit `let enum`

Ein Enum hat eine feste Liste von Varianten. Varianten ohne Felder sind
einfache Werte. Methoden stehen im Block, und `match` kann Varianten direkt
als Muster nennen. Fehlt ein Arm, nennt der Fehler die fehlenden Varianten.

#zeige(```typ
#let enum art(info, warnung, fehler) = {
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

Varianten mit Feldern verhalten sich wie `let type`. Sie haben Felder mit
Typen und Voreinstellungen und lassen sich mit `set`, `unset` und `show`
gestalten. `match` zerlegt sie.

#zeige(```typ
#let enum form(kreis(r is length), rechteck(b is length, h is length: 1cm), leer) = {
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

#zeige(```typ
#let enum art(info, fehler)
#let type notiz(inhalt, art is art: art.info) = {
  show: it => [#it.art.name: #it.inhalt]
}
#show notiz.where(art: art.fehler): set text(red)

#notiz[A] \
#set notiz(art: art.fehler)
#notiz[B] \
#unset notiz(art)
#notiz[C]
```)
