// Manual test for the fork's language in Typo. Each "CHECK" line says what you should see.

// 1. Highlighting: `type`, `enum`, `is` and `->` are colored like keywords and operators.
#type point(_ x: int | float, y: int | float = 0) {
  let length(p) = calc.sqrt(p.x * p.x + p.y * p.y)
  show: it => [(#it.x, #it.y)]
}
#enum kind(info, error)

// 2. Signature help: put the cursor inside the parentheses of `greet(`.
//    CHECK: `_ name: str`, `loud: bool = false` (with `=`, not `loud: false`).
#let greet(_ name: str, loud: bool = false) -> str = if loud { upper(name) } else { name }
#greet("ada", loud: true)

// 3. Quick Help / hover on `greet` above. CHECK: same notation, plus `-> str`.

// 4. Completion: type after `#point(3, y: 4).`. CHECK: `length`, `x`, `y`.
#point(3, y: 4).length()

// 5. Patterns with `is`. CHECK: the preview shows "right of 4".
#let p = (3, 4)
#if p is (x, y) and x > 0 [right of #y]

// 6. Function types. CHECK: the preview shows "true".
#let positive: int -> bool = n => n > 0
#positive(5)

// 7. Lint `maybe-none`. CHECK: a warning under `name.len()` in `unguarded`, none in `guarded`.
//    Then put `// @allow maybe-none` on the line above it: the warning goes away.
#let unguarded(_ name: str?) = name.len()
#let guarded(_ name: str?) = if name != none { name.len() } else { 0 }
#unguarded("abc") #guarded(none)

// 8. Error with a hint: remove the comment marker. CHECK: "expected int -> bool, found function"
//    with a hint about the number of arguments, marked at the right place.
// #let wrong: int -> bool = (a, b) => true

// 9. Old syntax: remove the comment marker. CHECK: the error "`let` cannot declare a type" with a hint.
// #let type old(x) = {}

// 10. Formatting (Typo's format command). CHECK: `type`, `enum`, `_ x: T` and `x: T = d` stay valid.
#kind.error #(kind.info is kind)

// 11. Parameters: a typed parameter is named, `_` makes it positional, `T?` may be left out.
//     CHECK: the preview shows "Ada / Dr. Ada (36) / Alan".
#let person(_ name: str, age: int?, title: str = "") = [#title #name #if age != none [(#age)]]
#person("Ada") / #person("Ada", title: "Dr.", age: 36) / #person(name: "Alan")

// 12. Signature help in `person(` above. CHECK: `_ name: str`, `age: int?`, `title: str = ""`.
//     Completion after `#person("Ada", `: CHECK `age` and `title`, not `name`.

// 13. A required named parameter: remove one comment marker at a time.
//     CHECK: both give "missing argument: size" with the hint "pass it by name, as in `size: ..`".
#let square-of(size: length) = box(width: size, height: size, fill: aqua)
#square-of(size: 8pt)
// #square-of()
// #square-of(1cm)

// 14. Wrong declarations: remove the comment marker. CHECK: "a parameter with a default is named",
//     hint "remove the `_`".
// #let f(_ a = 1) = a

// 15. Custom type fields follow the same rules. CHECK: the preview shows "Ada: Dr.".
#type member(_ name: str, title: str?) {
  show: it => [#it.name: #it.title]
}
#set member(title: "Dr.")
#member("Ada")

// 16. Field accessors: `.name` is short for `it => it.name` and only reads fields.
//     CHECK: the preview shows ("Ada", "Alan") / ("Alan", "Ada") / ("Bo", none) / 0.5.
#let staff = ((name: "Ada", age: 36, boss: (name: "Bo")), (name: "Alan", age: 41, boss: none))
#repr(staff.map(.name)) / #repr(staff.sorted(key: .age).rev().map(.name)) / #repr(staff.map(.boss?.name)) / #repr(.5)

// 17. Accessors cannot call methods: remove one comment marker at a time.
//     CHECK: "`len` is a method, not a field" with the hint `it => it.len()`.
// #("a",).map(.len)
//     CHECK: "a field accessor cannot call a method".
// #(1,).map(.len())
