#import "vorlage.typ": vorlage, zeige
#show: vorlage.with(
  "Seiten anpassen und seitenbezogen platzieren",
  seite: (header: align(right, text(8pt)[Kopfzeile des Dokuments])),
)

= Seitenbezogene Platzierung (`place(scope: "page")`)

Mit `scope: "page"` beziehen sich Ausrichtung und Versatz auf die ganze Seite
einschließlich der Ränder, nicht auf den Textbereich. Die roten Marken unten
sitzen deshalb in den Seitenecken. Ohne vertikale Ausrichtung bleibt die
Höhe der Aufrufstelle erhalten (blaues Quadrat links im Rand).

#zeige(rahmen: false, ```typ
#let marke(farbe) = square(size: 8pt, fill: farbe)
#place(scope: "page", top + left, marke(red))
#place(scope: "page", top + right, marke(red))
#place(scope: "page", bottom + left, marke(red))
#place(scope: "page", bottom + right, marke(red))
#place(scope: "page", left, dx: 8pt, marke(blue))
Diese Zeile hat links im Seitenrand ein blaues Quadrat.
```)

= Diese Seite ändern (`page.this`)

`page.this` ändert Einstellungen der aktuellen Seite, ohne einen Seitenumbruch
auszulösen. Hier bekommt die zweite Seite eine farbige Fläche, keine Kopfzeile
und breitere Seitenränder; der Absatz wird für die neue Breite neu umbrochen.

#zeige(rahmen: false, ```typ
#pagebreak()
#page.this(header: none, fill: aqua.lighten(40%), margin: (x: 4cm))
*Seite mit `page.this`:* keine Kopfzeile, hellblaue Fläche, breite Ränder.
#lorem(60)
```)

= Ab der nächsten Seite (`page.next`)

`page.next` gilt ab der nächsten Seite, bis zum nächsten echten
Seitenumbruch. Hier wechselt der Text auf der Folgeseite in zwei Spalten
mit asymmetrischen Rändern, ohne dass ein Umbruch erzwungen wird.

#zeige(rahmen: false, ```typ
#page.next(columns: 2, margin: (left: 3cm, right: 1.5cm), fill: none)
#set par(justify: true)
#lorem(1000)
```)
