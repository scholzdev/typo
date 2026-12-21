import Foundation
import TypstEngine

/// Line commands of the Editor menu: Move Line Up/Down, Duplicate Line, Join Lines, Comment Selection. Each returns
/// the edits and the selection afterwards, or nil when nothing applies. Ranges are UTF-16.
public enum LineEdit {
    public typealias Outcome = (edits: [Replacement], selection: NSRange)

    /// The lines `sel` reaches, from the start of the first to the end of the last before its line break. A selection
    /// that ends at the start of a line leaves that line out, as it selects only the break before it.
    static func block(_ ns: NSString, _ sel: NSRange) -> NSRange {
        let start = ns.lineRange(for: NSRange(location: min(sel.location, ns.length), length: 0)).location
        var end = min(NSMaxRange(sel), ns.length)
        if sel.length > 0, end > start, ns.character(at: end - 1) == 0x0A { end -= 1 }
        let last = ns.lineRange(for: NSRange(location: end, length: 0))
        var lastEnd = NSMaxRange(last)
        if lastEnd > last.location, ns.character(at: lastEnd - 1) == 0x0A { lastEnd -= 1 }
        return NSRange(location: start, length: max(lastEnd, end) - start)
    }

    /// The empty line after a final line break: there is nothing to move, and it stays last.
    private static func isFinalEmptyLine(_ ns: NSString, _ b: NSRange) -> Bool { b.length == 0 && b.location == ns.length && ns.length > 0 }

    /// Swaps the lines the selection reaches with the line above or below; the selection moves along.
    public static func moveLines(in text: String, selection sel: NSRange, up: Bool) -> Outcome? {
        let ns = text as NSString
        let b = block(ns, sel)
        guard !isFinalEmptyLine(ns, b) else { return nil }
        let lines = ns.substring(with: b)
        if up {
            guard b.location > 0 else { return nil }
            let prev = ns.lineRange(for: NSRange(location: b.location - 1, length: 0))
            let other = ns.substring(with: NSRange(location: prev.location, length: prev.length - 1))
            let shift = (other as NSString).length + 1
            return ([Replacement(range: NSRange(location: prev.location, length: NSMaxRange(b) - prev.location), text: lines + "\n" + other)],
                    NSRange(location: sel.location - shift, length: sel.length))
        }
        let nextStart = NSMaxRange(b) + 1
        guard nextStart < ns.length else { return nil }              // the empty line after a final break stays last
        let next = ns.lineRange(for: NSRange(location: nextStart, length: 0))
        let nextEnd = NSMaxRange(next) - (ns.character(at: NSMaxRange(next) - 1) == 0x0A ? 1 : 0)
        let other = ns.substring(with: NSRange(location: nextStart, length: nextEnd - nextStart))
        let shift = (other as NSString).length + 1
        return ([Replacement(range: NSRange(location: b.location, length: nextEnd - b.location), text: other + "\n" + lines)],
                NSRange(location: sel.location + shift, length: sel.length))
    }

    /// Copies the lines the selection reaches below themselves and selects in the copy what was selected.
    public static func duplicateLines(in text: String, selection sel: NSRange) -> Outcome? {
        let ns = text as NSString
        let b = block(ns, sel)
        guard !isFinalEmptyLine(ns, b) else { return nil }
        let lines = ns.substring(with: b)
        return ([Replacement(range: NSRange(location: NSMaxRange(b), length: 0), text: "\n" + lines)],
                NSRange(location: sel.location + b.length + 1, length: sel.length))
    }

    /// Joins the caret's line with the next one, or the selected lines into one. The indentation of a joined line
    /// becomes one space; the caret goes where the last join happened.
    public static func joinLines(in text: String, selection sel: NSRange) -> Outcome? {
        let ns = text as NSString
        let b = block(ns, sel)
        var end = NSMaxRange(b)
        if !ns.substring(with: b).contains("\n") {                    // one line: take the next one in
            guard end < ns.length else { return nil }
            let next = ns.lineRange(for: NSRange(location: end + 1, length: 0))
            end = NSMaxRange(next) - (NSMaxRange(next) > next.location && ns.character(at: NSMaxRange(next) - 1) == 0x0A ? 1 : 0)
        }
        let parts = ns.substring(with: NSRange(location: b.location, length: end - b.location)).components(separatedBy: "\n")
        var result = parts[0], caret = (result as NSString).length
        for part in parts.dropFirst() {
            let next = String(part.drop { $0 == " " || $0 == "\t" })
            let glue = result.isEmpty || next.isEmpty || result.hasSuffix(" ") || result.hasSuffix("\t") ? "" : " "
            caret = (result as NSString).length + (glue as NSString).length
            result += glue + next
        }
        return ([Replacement(range: NSRange(location: b.location, length: end - b.location), text: result)],
                NSRange(location: b.location + caret, length: 0))
    }

    /// Comment Selection: `// ` at the common indentation of the reached lines, or, when every non-blank line is a
    /// comment already, takes those markers off (with one space after them). Blank lines stay as they are.
    public static func toggleComment(in text: String, selection sel: NSRange) -> Outcome? {
        let ns = text as NSString
        let b = block(ns, sel)
        guard !isFinalEmptyLine(ns, b) else { return nil }
        var lines: [(start: Int, indent: Int, end: Int)] = []
        var s = b.location
        while true {
            let r = ns.lineRange(for: NSRange(location: s, length: 0))
            let breaks = NSMaxRange(r) > r.location && ns.character(at: NSMaxRange(r) - 1) == 0x0A
            let end = NSMaxRange(r) - (breaks ? 1 : 0)
            var i = s
            while i < end, [0x20, 0x09].contains(ns.character(at: i)) { i += 1 }
            lines.append((s, i - s, end))
            guard breaks, NSMaxRange(r) <= NSMaxRange(b) else { break }
            s = NSMaxRange(r)
        }
        let filled = lines.filter { $0.start + $0.indent < $0.end }
        let targets = filled.isEmpty ? lines : filled
        func isComment(_ l: (start: Int, indent: Int, end: Int)) -> Bool {
            let at = l.start + l.indent
            return at + 2 <= l.end && ns.substring(with: NSRange(location: at, length: 2)) == "//"
        }
        var edits: [Replacement] = []
        if !filled.isEmpty, filled.allSatisfy(isComment) {
            for l in filled {
                let at = l.start + l.indent
                let n = at + 2 < l.end && ns.character(at: at + 2) == 0x20 ? 3 : 2
                edits.append(Replacement(range: NSRange(location: at, length: n), text: ""))
            }
        } else {
            let column = targets.map(\.indent).min() ?? 0
            for l in targets { edits.append(Replacement(range: NSRange(location: l.start + column, length: 0), text: "// ")) }
        }
        guard !edits.isEmpty else { return nil }
        // A selection keeps its start before a marker added at its first line; a caret moves along with its text.
        func mapped(_ p: Int, caret: Bool) -> Int {
            edits.reduce(p) { acc, e in
                if e.range.length > 0 { return acc - (e.range.location < p ? min(e.range.length, p - e.range.location) : 0) }
                return acc + (e.range.location < p || (caret && e.range.location == p) ? (e.text as NSString).length : 0)
            }
        }
        let a = mapped(sel.location, caret: sel.length == 0), z = sel.length == 0 ? a : mapped(NSMaxRange(sel), caret: true)
        return (edits, NSRange(location: a, length: z - a))
    }
}

extension Buffer {
    private func run(_ o: LineEdit.Outcome?, _ name: String.LocalizationValue) -> NSRange? {
        guard let o else { return nil }
        apply(o.edits, actionName: String(localized: name, bundle: .module))
        return o.selection
    }

    /// Move Line Up/Down as one undo step; returns the new selection, nil at the first or last line.
    public func moveLines(_ selection: NSRange, up: Bool) -> NSRange? {
        run(LineEdit.moveLines(in: storage.string, selection: selection, up: up), up ? "Move Line Up" : "Move Line Down")
    }

    public func duplicateLines(_ selection: NSRange) -> NSRange? {
        run(LineEdit.duplicateLines(in: storage.string, selection: selection), "Duplicate Line")
    }

    public func joinLines(_ selection: NSRange) -> NSRange? {
        run(LineEdit.joinLines(in: storage.string, selection: selection), "Join Lines")
    }

    /// Comment Selection with Typst's `//`; nil in other files, whose comment syntax differs.
    public func toggleComment(_ selection: NSRange) -> NSRange? {
        guard isTypst else { return nil }
        return run(LineEdit.toggleComment(in: storage.string, selection: selection), "Comment Selection")
    }

    /// Shift Right/Left: one indentation level for every reached line, wherever the caret is.
    public func shiftLines(_ selection: NSRange, right: Bool) -> NSRange? {
        right ? run(Indent.indent(in: storage.string, from: selection, settings: indentSettings, anywhere: true), "Shift Right")
              : run(Indent.outdent(in: storage.string, from: selection, settings: indentSettings, anywhere: true), "Shift Left")
    }
}
