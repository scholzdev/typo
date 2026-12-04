#import "vorlage.typ": vorlage, zeige

// Das Raster gilt für die ganze Seite. Die Hilfslinien alle 14pt im
// Hintergrund machen es sichtbar.
#show: vorlage.with("Grundlinienraster", seite: (
  paper: "a5",
  margin: (x: 1.5cm, top: 2.8cm, bottom: 1.5cm),
  baseline-grid: 14pt,
  background: rect(width: 100%, height: 100%, fill: tiling(
    size: (4pt, 14pt),
    line(length: 2pt, stroke: 0.5pt + aqua),
  )),
))
#set text(lang: "de", size: 10pt, top-edge: 0.8em, bottom-edge: -0.2em)
#set par(leading: 14pt - 1em, justify: true)

= Grundlinienraster

`page(baseline-grid: 14pt)` richtet die Grundlinien aller Zeilen am Raster
aus. Die blauen Hilfslinien im Hintergrund liegen genau auf diesem Raster.
Überschriften, Abstände und größerer Text rücken auf die nächste Rasterlinie.
Eine Initiale wird so skaliert, dass sie zum Zeilenabstand des Rasters passt.

```typ
#set page(baseline-grid: 14pt, ...)
#set text(top-edge: 0.8em, bottom-edge: -0.2em)
#set par(leading: 14pt - 1em)

#drop-cap(lines: 3)[L]orem ipsum ...
```

#drop-cap(lines: 3)[L]orem ipsum dolor sit amet, consectetur adipiscing elit,
sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad
minim veniam, quis nostrud exercitation ullamco laboris.

#text(15pt)[Größerer Text belegt zwei Rasterschritte je Zeile.]

#lorem(40)
