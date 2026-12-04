#import "vorlage.typ": vorlage, zeige
#show: vorlage.with("Text, Schrift und Strukturelemente")

Die Beispiele für japanischen und arabischen Text nutzen die macOS-Schriften
_Hiragino Mincho ProN_ und _Geeza Pro_.

= Ruby (Lesehilfen)

`ruby` setzt eine kleine Lesehilfe (Furigana) über oder unter den Grundtext.
Gruppen lassen sich auch einzeln zuordnen.

#zeige(```typ
#set text(font: "Hiragino Mincho ProN", lang: "ja", size: 14pt)
#ruby[漢字][かんじ]を読む。
#ruby(("東", "京"), ("とう", "きょう"))
#ruby(position: bottom)[汉字][hànzì]
```)

= Ruby-Überhang auf Kana

Mit `set ruby(overhang: true)` darf eine breite Lesehilfe über benachbarte
Kana ragen, statt den Grundtext auseinanderzuziehen. Über Kanji und am
Zeilenende ragt sie nicht. Oben ohne, unten mit Überhang.

#zeige(```typ
#set text(font: "Hiragino Mincho ProN", lang: "ja", size: 14pt)
あの#ruby[京][きょう]へ行く。

#set ruby(overhang: true)
あの#ruby[京][きょう]へ行く。
```)

= Warichu (zweizeilige Einschübe)

`warichu` setzt eine Anmerkung zweizeilig in kleiner Schrift mitten in die
Zeile, wie im japanischen Satz üblich. Lange Einschübe laufen über das
Zeilenende hinaus weiter.

#zeige(```typ
#set text(font: "Hiragino Mincho ProN", lang: "ja", size: 14pt)
本文の途中に#warichu[二行に分けて小さく組む注記]を入れる。

#block(width: 7cm)[
  #set par(justify: true)
  本文の途中に#warichu[行をまたいで続く長めの割注で、次の行でも二行に分けて組まれる]本文が続く。
]
```)

= Kashida-Ausgleich für Arabisch

Beim Blocksatz arabischer Texte kann der Fork die Verbindungen zwischen
Buchstaben verlängern (Kashida, Tatweel), statt nur die Wortabstände zu
dehnen. Das ist optional und wird mit
`justification-limits: (kashida: (max: ...))` eingeschaltet. Oben ohne, unten mit Kashida.

#zeige(```typ
#set text(lang: "ar", font: "Geeza Pro", size: 13pt)
#set par(justify: true)
#let probe = [بسم الله الرحمن الرحيم، يمكن ضبط السطر بإطالة الوصلات بين الحروف.]

#block(width: 7cm, stroke: 0.5pt + gray, inset: 4pt, probe)

#set par(justification-limits: (kashida: (max: 1em)))
#block(width: 7cm, stroke: 0.5pt + gray, inset: 4pt, probe)
```)

= Fett und kursiv erzeugen (Synthese)

Hat eine Schrift keinen fetten oder kursiven Schnitt, kann Typst ihn mit
`text(synthesis: ...)` künstlich erzeugen: verstärkte Konturen für Fett,
geneigte Glyphen für Kursiv. _Chalkduster_ hat nur einen Schnitt.

#zeige(```typ
#set text(font: "Chalkduster", size: 13pt)
Ohne: Normal *Fett* _Kursiv_

#set text(synthesis: ("weight", "style"))
Mit: Normal *Fett* _Kursiv_ *_Beides_*
```)

= Aufzählungen fortsetzen (`resume`)

Mit `set enum(resume: true)` zählt eine Aufzählung dort weiter, wo die
vorige aufgehört hat, auch wenn Text dazwischen steht.

#zeige(```typ
+ Ofen vorheizen
+ Form einfetten

Während der Ofen heizt, den Teig anrühren.

#set enum(resume: true)
+ Teig einfüllen
+ 30 Minuten backen
```)

= Verweise auf Aufzählungspunkte

Einzelne Punkte einer nummerierten Liste bekommen ein Label und lassen sich
mit `@label` referenzieren. `supplement` legt das Wort vor der Nummer fest;
bei verschachtelten Punkten zeigt der Verweis die volle Nummer.

#zeige(```typ
#set enum(supplement: [Schritt])

+ Mehl abwiegen <wiegen>
+ Teig kneten
  + Einmal falten <falten>
  + Flach drücken

Wiederhole @falten, bis der Teig glatt ist.
@wiegen darf man nicht auslassen.
```)

= Nummerierungsmuster mit geschweiften Klammern

In einem Muster mit geschweiften Klammern zählen nur die geklammerten
Symbole; alles andere bleibt wörtlich. So kann ein Muster Buchstaben
enthalten, die sonst zählen würden, und Zahlsysteme ohne eigenes Symbol per
Namen ansprechen. In Aufzählungen bekommt jede Ebene ihren eigenen Trenner
aus dem Muster: Ebene 1 endet auf `.`, Ebene 2 auf `)`.

#zeige(```typ
#numbering("Teil {I}", 4) \
#numbering("Index {a}", 2) \
#numbering("{{{roman}}}", 5) \
#numbering("{chinese.trad}", 12)

#set enum(numbering: "{1}.{a})")
+ Erste Ebene
  + Zweite Ebene
  + Noch eine
+ Wieder oben
```)

= Formulare

`form` mit Textfeldern, Kontrollkästchen, Optionsfeldern, Auswahllisten,
Schaltflächen und Unterschriftsfeldern. Im PDF sind das echte, ausfüllbare
Formularfelder (im PDF-Betrachter anklicken); im HTML-Export werden es
HTML-Formularelemente.

#zeige(```typ
#form[
  #set form.textbox(width: 6cm)
  #form.label(<name>)[Name:] #form.textbox() <name>

  #form.label(<info>)[Über mich:]
  #form.textbox(kind: "multi-line") <info>

  #grid(
    columns: 2, gutter: 0.4em, align: horizon,
    [#form.checkbox(checked: true) <vegi>], form.label(<vegi>)[Vegetarisch],
    [#form.checkbox() <vegan>], form.label(<vegan>)[Vegan],
  )

  #form.radio-group(
    title: [Lieblingssatzsystem?],
    selected: <typst>,
    grid(
      columns: 2, gutter: 0.4em, align: horizon,
      [#form.radio() <typst>], form.label(<typst>)[Typst],
      [#form.radio() <latex>], form.label(<latex>)[LaTeX],
    ),
  )

  #form.choice(options: ("Schokolade", "Vanille", "Erdbeere"), value: "Vanille")

  #form.signature()

  #form.button(action: "reset")[Zurücksetzen]
]
```)

= Warnung bei nicht darstellbaren Zeichen

Findet keine Schrift eine Glyphe für ein Zeichen, gibt Typst jetzt eine
Warnung aus, statt still ein leeres Kästchen zu setzen. *Die Warnung beim
Kompilieren dieser Datei ist also beabsichtigt.*

#zeige(```typ
#set text(fallback: false)
Ein Zeichen aus dem privaten Bereich: #str.from-unicode(0xE123)
```)
