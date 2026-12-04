#import "vorlage.typ": vorlage, zeige
#show: vorlage.with("Randnotizen", seite: (margin: (left: 2cm, right: 5cm)))

= Randnotizen (`margin-note`)

`margin-note` setzt eine Notiz in den Seitenrand, neben die Zeile, in der sie
aufgerufen wird. Im Text selbst hinterlässt der Aufruf keine Spur. Überlappen
sich Notizen, rutschen die späteren nach unten. Damit Platz ist, hat diese
Seite einen breiten rechten Rand.

#zeige(rahmen: false, ```typ
#let notiz(body) = margin-note(text(size: 0.8em, fill: blue, body))

#set par(justify: true)
Typst ist ein Satzsystem auf Basis von Auszeichnungen.#notiz[Entwickelt
in Berlin.] Es soll so mächtig sein wie LaTeX#notiz[Ein Satzsystem aus dem
Jahr 1984.], aber viel leichter zu lernen.
Diese Notiz sitzt eine Zeile tiefer.#margin-note(dy: 1em)[Mit `dy: 1em`.]
#lorem(40)
Links geht es auch.#margin-note(side: left, gap: 4pt)[Links.]
```)
