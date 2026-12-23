import Foundation
import TypstEngine

/// A hayagriva file's entries, or why they can't be read.
struct HayagrivaFile: Sendable {
    let entries: [BibTeXEntry]
    let error: String?
}

/// Hayagriva YAML for the bibliography form, which shows it like a `.bib` file but never writes it: rewriting an entry
/// would lose the comments and layout of a hand-written file.
public enum Hayagriva {
    static func isYAML(_ path: String) -> Bool { ["yml", "yaml"].contains((path as NSString).pathExtension.lowercased()) }

    /// The entries in file order, or why they can't be read. Nested values become fields of their own ("parent title").
    /// Hayagriva's parser wants a known `type` in every entry, so other YAML files give an error.
    public static func entries(in text: String) -> (entries: [BibTeXEntry], error: String?) {
        guard let file = try? JSONSerialization.jsonObject(with: Bridge.hayagrivaFields(text)) as? [String: Any] else { return ([], nil) }
        let entries = (file["entries"] as? [[String: Any]] ?? []).map { e in
            let fields = e["fields"] as? [String: Any] ?? [:]
            return BibTeXEntry(type: fields["type"] as? String ?? "misc", key: e["key"] as? String ?? "", fields: flatten(fields))
        }
        return (entries, file["error"] as? String)
    }

    @concurrent static func parse(_ text: String) async -> HayagrivaFile {
        let r = entries(in: text)
        return HayagrivaFile(entries: r.entries, error: r.error)
    }

    /// The order hayagriva's documentation lists them in, the work's own fields before its parent's.
    private static let order = ["type", "title", "author", "date", "editor", "affiliated", "publisher", "location", "organization", "issue", "chapter",
                                "volume", "volume-total", "edition", "page-range", "page-total", "time-range", "runtime", "url", "serial-number",
                                "language", "archive", "archive-location", "call-number", "note", "abstract", "genre", "parent"]

    private static func flatten(_ fields: [String: Any], prefix: String = "") -> [BibTeXEntry.Field] {
        let names = fields.keys.sorted { (order.firstIndex(of: $0) ?? order.count, $0) < (order.firstIndex(of: $1) ?? order.count, $1) }
        return names.flatMap { name -> [BibTeXEntry.Field] in
            let value = fields[name]!, label = prefix + name
            func field(_ name: String, _ value: String) -> BibTeXEntry.Field { .init(name: name, value: value) }
            switch name {
            case "type": return prefix.isEmpty ? [] : [field(label, text(value))]
            case "author", "editor": return [field(label, people(value))]
            case "affiliated": return list(value).map { field(prefix + text($0["role"] ?? ""), people($0["names"] ?? "")) }
            case "parent":
                let parents = list(value)
                return parents.enumerated().flatMap { i, p in flatten(p, prefix: label + (i == 0 ? " " : " \(i + 1) ")) }
            case "serial-number":       // `doi`, `isbn`… under their own names, as in BibTeX
                guard let numbers = value as? [String: Any] else { return [field(label, text(value))] }
                return numbers.keys.sorted().map { field(prefix + $0, text(numbers[$0]!)) }
            default:
                guard let parts = value as? [String: Any] else { return [field(label, text(value))] }
                // `{value, short}`, `{value, date}` or `{name, location}`: the first one is the field itself.
                let main = parts["value"] ?? parts["name"]
                return (main.map { [field(label, text($0))] } ?? [])
                    + parts.keys.sorted().filter { $0 != "value" && $0 != "name" }.map { field("\(label) \($0)", text(parts[$0]!)) }
            }
        }
    }

    /// Hayagriva writes a list of one as the element itself.
    private static func list(_ value: Any) -> [[String: Any]] { value as? [[String: Any]] ?? (value as? [String: Any]).map { [$0] } ?? [] }

    private static func people(_ value: Any) -> String {
        (value as? [Any] ?? [value]).map { p in
            guard let parts = p as? [String: Any] else { return text(p) }
            let last = [parts["prefix"], parts["name"]].compactMap { $0.map(text) }.joined(separator: " ")
            return ([last] + [parts["given-name"], parts["suffix"]].compactMap { $0.map(text) }).joined(separator: ", ")
        }.joined(separator: " and ")
    }

    private static func text(_ value: Any) -> String {
        switch value {
        case is NSNull: ""
        case let s as String: s
        case let a as [Any]: a.map(text).joined(separator: ", ")
        default: "\(value)"
        }
    }
}

extension Buffer {
    /// Shown in the bibliography form unless the window switched to the source: `.bib`, and YAML that is a bibliography.
    public var hasBibliographyForm: Bool {
        let _ = project.hayagrivaRevision
        return BibTeX.isFormEditable(path.raw) || (Hayagriva.isYAML(path.raw) && (isHayagriva || isSynced))
    }

    /// The form can show this file but not edit it.
    public var isFormReadOnly: Bool { isSynced || Hayagriva.isYAML(path.raw) }

    /// A buffer just created from the text `file` was parsed from.
    func seedHayagriva(_ file: HayagrivaFile) {
        hayagriva = (lastSeq, file)
        isHayagriva = !file.entries.isEmpty
    }

    /// Looks again whether a YAML file is a bibliography. Called when the file is shown, not while it is edited: the
    /// form would replace the editor under someone typing a first entry.
    public func updateHayagriva() async {
        guard Hayagriva.isYAML(path.raw) else { return }
        let seq = lastSeq, project = project
        let now = await !parsedHayagriva().entries.isEmpty
        guard seq == lastSeq, now != isHayagriva else { return }
        isHayagriva = now
        project.hayagrivaRevision += 1
    }

    /// The file's entries for the form, with the parse error of a YAML file. Those of a YAML file are as of its last
    /// parse; after an edit, `updateBibliographyEntries` brings them up to date.
    public var bibliographyEntries: (entries: [BibTeXEntry], error: String?) {
        let _ = project.bibliographyRevision       // read again after every edit to the file, ours or the text view's
        guard Hayagriva.isYAML(path.raw) else { return (BibTeX.entries(in: storage.string), nil) }
        let _ = project.hayagrivaRevision
        return hayagriva.map { ($0.file.entries, $0.file.error) } ?? ([], nil)
    }

    public func updateBibliographyEntries() async {
        if Hayagriva.isYAML(path.raw) { _ = await parsedHayagriva() }
    }

    /// The parse of the text as it is now. Each text is parsed once, off the main actor, however many callers want it.
    private func parsedHayagriva() async -> HayagrivaFile {
        let seq = lastSeq, project = project       // held, as the buffer doesn't own it
        if let h = hayagriva, h.seq == seq { return h.file }
        let task: Task<HayagrivaFile, Never>
        if let p = hayagrivaParse, p.seq == seq {
            task = p.task
        } else {
            let text = storage.string
            task = Task { await Hayagriva.parse(text) }
            hayagrivaParse = (seq, task)
        }
        let file = await task.value
        if hayagrivaParse?.seq == seq {       // neither superseded nor already stored by another caller
            hayagrivaParse = nil
            hayagriva = (seq, file)
            project.hayagrivaRevision += 1
        }
        return file
    }
}
