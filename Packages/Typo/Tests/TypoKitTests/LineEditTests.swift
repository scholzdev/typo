import Foundation
import Testing
@testable import TypoKit
import TypstEngine

@Suite struct LineEditTests {
    /// Applies `o` to `text`; the selection is shown as `[` and `]` (or `|` for a caret) in the result.
    func run(_ text: String, _ f: (String, NSRange) -> LineEdit.Outcome?) -> String? {
        let (plain, sel) = parse(text)
        guard let o = f(plain, sel) else { return nil }
        var out = plain as NSString
        for e in o.edits.sorted(by: { $0.range.location > $1.range.location }) { out = out.replacingCharacters(in: e.range, with: e.text) as NSString }
        let s = o.selection
        if s.length == 0 { return out.replacingCharacters(in: NSRange(location: s.location, length: 0), with: "|") }
        return (out.replacingCharacters(in: NSRange(location: NSMaxRange(s), length: 0), with: "]") as NSString)
            .replacingCharacters(in: NSRange(location: s.location, length: 0), with: "[")
    }

    func parse(_ marked: String) -> (String, NSRange) {
        let ns = marked as NSString
        if case let c = ns.range(of: "|"), c.location != NSNotFound { return (ns.replacingCharacters(in: c, with: ""), NSRange(location: c.location, length: 0)) }
        let a = ns.range(of: "["), z = ns.range(of: "]")
        let plain = (ns.replacingCharacters(in: z, with: "") as NSString).replacingCharacters(in: a, with: "")
        return (plain, NSRange(location: a.location, length: z.location - a.location - 1))
    }

    @Test func movesTheCaretLine() {
        #expect(run("a\nb|b\nc\n") { LineEdit.moveLines(in: $0, selection: $1, up: true) } == "b|b\na\nc\n")
        #expect(run("a\nb|b\nc\n") { LineEdit.moveLines(in: $0, selection: $1, up: false) } == "a\nc\nb|b\n")
        #expect(run("a\nb|") { LineEdit.moveLines(in: $0, selection: $1, up: false) } == nil)
        #expect(run("a|\nb") { LineEdit.moveLines(in: $0, selection: $1, up: true) } == nil)
    }

    @Test func movesSelectedLinesButNotTheLineAfterABreak() {
        #expect(run("x\n[a\nb\n]c\n") { LineEdit.moveLines(in: $0, selection: $1, up: true) } == "[a\nb\n]x\nc\n")
        #expect(run("x\n[a\nb\n]c\n") { LineEdit.moveLines(in: $0, selection: $1, up: false) } == "x\nc\n[a\nb\n]")
    }

    @Test func theEmptyLastLineStaysLast() {
        #expect(run("a\nb|\n") { LineEdit.moveLines(in: $0, selection: $1, up: false) } == nil)
        #expect(run("a\nb\n|") { LineEdit.moveLines(in: $0, selection: $1, up: true) } == nil)
        #expect(run("a\nb\n|") { LineEdit.duplicateLines(in: $0, selection: $1) } == nil)
    }

    @Test func duplicatesBelow() {
        #expect(run("a|b\nc") { LineEdit.duplicateLines(in: $0, selection: $1) } == "ab\na|b\nc")
        #expect(run("[a\nb]\n") { LineEdit.duplicateLines(in: $0, selection: $1) } == "a\nb\n[a\nb]\n")
    }

    @Test func joinsLines() {
        #expect(run("a|\n    b\nc") { LineEdit.joinLines(in: $0, selection: $1) } == "a |b\nc")
        #expect(run("[a\n  b\n c]") { LineEdit.joinLines(in: $0, selection: $1) } == "a b |c")
        #expect(run("a\nb|") { LineEdit.joinLines(in: $0, selection: $1) } == nil)
        #expect(run("a |\nb") { LineEdit.joinLines(in: $0, selection: $1) } == "a |b")
    }

    @Test func commentsAtTheCommonIndentation() {
        #expect(run("  a|\n") { LineEdit.toggleComment(in: $0, selection: $1) } == "  // a|\n")
        #expect(run("[  a\n\n    b]\n") { LineEdit.toggleComment(in: $0, selection: $1) } == "[  // a\n\n  //   b]\n")
        #expect(run("|a") { LineEdit.toggleComment(in: $0, selection: $1) } == "// |a")
    }

    @Test func uncommentsWhenEveryLineIsAComment() {
        #expect(run("  // a|\n") { LineEdit.toggleComment(in: $0, selection: $1) } == "  a|\n")
        #expect(run("[//a\n  // b]") { LineEdit.toggleComment(in: $0, selection: $1) } == "[a\n  b]")
        #expect(run("[// a\nb]") { LineEdit.toggleComment(in: $0, selection: $1) } == "[// // a\n// b]")
    }
}
