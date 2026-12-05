#import "vorlage.typ": vorlage, zeige
#show: vorlage.with("Language: none, errors, return types and enums")
#set text(lang: "en")

This document shows the fork's newer language features: `unset` for custom
types, patterns with `is` in `if` and `while`, `try`/`catch`, the operators
`??` and `?.`, optional types `T?`, return and function types, and enums with
`enum`.

= `unset` for custom types

`unset` resets fields of a custom type to their defaults, one at a time or all
at once. It applies until the end of the block.

#zeige(```typ
#type message(body, kind: "info" | "error" = "info") {
  show: it => box(stroke: 0.5pt, inset: 3pt, [#it.kind: #it.body])
}
#set message(kind: "error")
#message[A]
#[
  #unset message(kind)
  #message[B]
]
#message[C]
```)

= Patterns with `is` in `if` and `while`

`value is pattern` tests a pattern like a `match` arm and yields a boolean. As
the condition of `if` or `while`, the names from the pattern are available in
the then branch or the loop body. Only parentheses bind new names; a bare name
after `is` is a value, such as a type. After `and` the names are already
known. A typed subpattern like `m is str` does not match `none`.

#zeige(```typ
#let pair = (1, 2)
#if pair is (a, b) [#a and #b] else [not a pair]

#let value = "x"
#if value is int [number #value] else [not a number]

#let author = (name: "Ada", mail: none)
#if author is (name: n, ..) [Name: #n] \
#if author is (mail: m is str, ..) [Mail: #m] else [no mail]

#let point = (3, -1)
#if point is (x, y) and x > 0 [right, at height #y]

#let list = (1, 2, 3)
#while list is (head, ..rest) {
  list = rest
  [#head ]
}
```)

= `try` and `catch`

`try` evaluates a block. If it fails, the `catch` block applies instead.
`catch e` binds the error as a dictionary with `message`, `hints` and
`errors`.

#zeige(```typ
#let n = try { int("twelve") } catch { 0 }
#n

#try { assert(1 > 2, message: "one is not greater") } catch e [
  Error: #e.message
]
```)

= `??`, `?.` and `T?`

`a ?? b` is `b` if `a` is none, otherwise `a`. `b` is only evaluated when
needed. With `?.` a chain stops at `none` and yields `none`, also for a missing
dictionary key. `T?` means `T | none`. The lint rule `maybe-none` reports uses
of such values without a check (see `werkzeuge/lint.typ`).

#zeige(```typ
#let config = (title: none, author: (name: "Ada"))

#(config.title ?? "Untitled") \
#config?.author?.name \
#(config?.publisher?.city ?? "no publisher") \
#repr(config?.publisher?.city.len())

#let color-of(c: color? = none) = c ?? black
#repr(color-of()) and #repr(color-of(c: red)) \
#(5 is int?) #(none is int?) #("a" is int?)
```)

= Return and function types

Functions defined with `let` can declare their return type after `->`. It is
checked when the function returns. A function type like `int -> bool` or
`(int, str) -> bool` works wherever a type is expected: after `:`, after `is`
and after `->`. It checks the number of parameters and their declared types.

#zeige(```typ
#let perimeter(_ w: length, _ h: length) -> length = 2 * (w + h)
#let sign(_ x: int) -> str? = if x > 0 { "positive" } else if x < 0 { "negative" }

#(perimeter(2cm, 1cm).cm()) cm \
#repr(sign(3)) #repr(sign(0))

#let wrong() -> int = "three"
#try { wrong() } catch e [Error: #e.message]

#let apply(_ f: int -> int, _ x: int) -> int = f(x)
#let positive: int -> bool = x => x > 0
#apply(x => x * 2, 3) #positive(-1) \
#(calc.abs is int -> int) #(((a, b) => a) is int -> int)
```)

= Enums with `enum`

An enum has a fixed list of variants. Variants without fields are plain
values. Methods go in the block, and `match` can name variants directly as
patterns. If an arm is missing, the error names the missing variants.

#zeige(```typ
#enum level(info, warning, error) {
  let color(l) = match l {
    level.info => blue,
    level.warning => orange,
    level.error => red,
  }
}

#for l in level.variants() [
  #text(fill: l.color())[#l.name] #h(1em)
]

#(level.error is level) #(level.info == level.info) #(level.info == level.error)

#try { match level.error { level.info => 1 } } catch e [
  #e.message: #e.hints.join()
]
```)

== Variants with fields

Variants with fields behave like custom types declared with `type`. They have
fields with types and defaults and can be styled with `set`, `unset` and
`show`. `match` destructures them.

#zeige(```typ
#enum shape(circle(_ r: length), rectangle(_ w: length, h: length = 1cm), empty) {
  let width(s) = match s {
    shape.circle(r) => 2 * r,
    shape.rectangle(w, ..) => w,
    shape.empty => 0pt,
  }
  show: it => box(stroke: 0.5pt, inset: 2pt)[#it.func()]
}

#shape.circle(2pt).width() / #shape.rectangle(3pt, h: 1pt).width() /
#shape.empty.width() / #(shape.circle(1pt) is shape)

#show shape.circle: set text(blue)
#shape.circle(1pt) #shape.rectangle(1pt)
```)

== Enum fields in custom types

Types and enums apply to the whole block, even before their declaration. Here
`note` uses the enum `level`, which only follows afterwards.

#zeige(```typ
#type note(body, level: level = level.info) {
  show: it => [#it.level.name: #it.body]
}
#enum level(info, error)
#show note.where(level: level.error): set text(red)

#note[A] \
#set note(level: level.error)
#note[B] \
#unset note(level)
#note[C]
```)
