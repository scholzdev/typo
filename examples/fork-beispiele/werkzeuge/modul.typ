/// Ein kleines Modul, um `typst doc` zu zeigen. Die Doc-Kommentare mit drei
/// Schrägstrichen erscheinen auch beim Hovern im Editor.

/// Berechnet den Kardinalsinus $sinc(x) = sin(x) / x$.
///
/// ```example
/// #sinc(0) \
/// #calc.round(sinc(1), digits: 3)
/// ```
/// -> float
#let sinc(
  /// Das Argument. -> int | float
  x,
) = if x == 0 { 1.0 } else { calc.sin(x) / x }

/// Setzt einen Hinweis in einen farbigen Kasten.
///
/// ```example
/// #hinweis[Bitte beachten.]
/// #hinweis(farbe: red)[Achtung!]
/// ```
/// -> content
#let hinweis(
  /// Die Hintergrundfarbe des Kastens.
  farbe is color: yellow,
  /// Der Inhalt.
  body,
) = block(fill: farbe.lighten(70%), inset: 6pt, radius: 3pt, body)

#let _intern = "wird nicht dokumentiert"
