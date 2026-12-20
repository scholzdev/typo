import Foundation

/// What a Bookends sync writes; the target file's extension decides.
public enum BookendsFormat: String, CaseIterable, Sendable {
    case bibtex, hayagriva

    public init?(path: String) {
        switch (path as NSString).pathExtension.lowercased() {
        case "bib": self = .bibtex
        case "yml", "yaml": self = .hayagriva
        default: return nil
        }
    }

    public var fileExtension: String { self == .bibtex ? "bib" : "yml" }
}

/// The key a reference got at a sync, and its key in Bookends then (cleaned; empty when the key was generated).
public struct BookendsKey: Codable, Equatable, Sendable {
    var own: String
    var key: String
}

/// By the reference's Bookends ID.
public typealias BookendsKeys = [String: BookendsKey]

/// Bookends references as BibTeX or as hayagriva YAML, Typst's own format. Typst rejects a whole bibliography for one
/// repeated key or malformed entry, so everything is cleaned and escaped here.
public enum BookendsExport {
    static let header = "Synced from Bookends by Typo \u{2014} edit in Bookends; changes here are overwritten."

    /// The target file's text, how many entries it has and `known` brought up to date for the next sync.
    public static func file(_ items: [BookendsItem], format: BookendsFormat, known: BookendsKeys = [:]) -> (text: String, count: Int, keys: BookendsKeys) {
        let (refs, keys) = references(items, known: known)
        let body = refs.map { format == .bibtex ? BibTeX.format(bibtex($0)) : yaml($0) }.joined(separator: "\n\n")
        return ((format == .bibtex ? "% " : "# ") + header + "\n" + (body.isEmpty ? "" : "\n" + body + "\n"), refs.count, keys)
    }

    // MARK: Reading the fields

    enum Kind { case article, newspaper, book, chapter, paper, thesis, patent, web, misc }

    struct Reference: Equatable {
        var key = "", kind = Kind.article
        var title = "", authors: [String] = [], editors: [String] = []
        /// The journal, the book of a chapter or the proceedings of a paper.
        var container = ""
        var volume = "", issue = "", pages = "", publisher = "", location = "", edition = "", degree = ""
        var year: String?, month: Int?, day: Int?
        var doi = "", url = "", isbn = "", issn = ""
    }

    /// Every item with something to cite, each under its own key. The key of the last sync stays until the item's key in
    /// Bookends changes, so a citation never moves to another reference. Among new items a key from Bookends wins over a
    /// generated one, and only it may reuse the key of a reference that is gone.
    static func references(_ items: [BookendsItem], known: BookendsKeys = [:]) -> (refs: [Reference], keys: BookendsKeys) {
        let kept = items.map { (item: $0, key: citeKey($0.citekey)) }
            .filter { !$0.key.isEmpty || !$0.item.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        func held(_ item: BookendsItem, _ key: String) -> String? { known[item.id].flatMap { key.isEmpty || key == $0.own ? $0.key : nil } }
        var taken = Set(kept.compactMap { held($0.item, $0.key) })
        var used = taken.union(kept.map(\.key)).union(known.values.map(\.key))
        var current: BookendsKeys = [:]
        let refs = kept.map { item, key in
            var r = reference(item)
            if let h = held(item, key) {
                r.key = h
            } else {
                r.key = !key.isEmpty && !taken.contains(key) ? key : free(key.isEmpty ? generatedKey(r, id: item.id) : key, used: used)
            }
            used.insert(r.key); taken.insert(r.key)
            current[item.id] = BookendsKey(own: key, key: r.key)
            return r
        }
        // References that are gone keep their keys too, unless one was reused.
        return (refs, known.filter { !taken.contains($0.value.key) }.merging(current) { $1 })
    }

    /// `base`, or `basea`, `baseb`… as reference managers do for a repeated author and year.
    private static func free(_ base: String, used: Set<String>) -> String {
        if !used.contains(base) { return base }
        let letters = "abcdefghijklmnopqrstuvwxyz".map { base + String($0) }
        return letters.first { !used.contains($0) } ?? (2...).lazy.map { "\(base)-\($0)" }.first { !used.contains($0) }!
    }

    /// Only what `@key` can spell in Typst; other characters are dropped.
    static func citeKey(_ raw: String) -> String {
        let kept = raw.precomposedStringWithCanonicalMapping.unicodeScalars.filter { $0.properties.isXIDContinue || "-_:.".unicodeScalars.contains($0) }
        return String(String.UnicodeScalarView(kept)).trimmingCharacters(in: CharacterSet(charactersIn: "-:."))
    }

    private static func generatedKey(_ r: Reference, id: String) -> String {
        let name = (r.authors.first ?? r.editors.first)?.components(separatedBy: ",").first ?? r.title.split(separator: " ").first { $0.count > 3 }.map(String.init) ?? ""
        let key = citeKey(BibTeX.suggestedKey(author: name + ",", year: r.year ?? "") ?? "")
        return key.contains(where: \.isLetter) ? key : "bookends" + id
    }

    static func reference(_ i: BookendsItem) -> Reference {
        var r = Reference()
        let volume = clean(i.volume), journal = clean(i.journal)
        r.title = clean(i.title)
        r.authors = names(i.authors); r.editors = names(i.editors)
        r.publisher = clean(i.publisher); r.location = clean(i.location)
        r.pages = clean(i.pages).replacing(/\s*[-\u{2013}\u{2014}]+\s*/, with: "-")
        (r.year, r.month, r.day) = date(i.date)
        // Bookends' default types; a type added by the user is `misc`.
        switch i.type {
        case 7, 8, 9, 10, 15: r.kind = .article
        case 12: r.kind = .newspaper
        case 2, 6: r.kind = .book
        case 3: r.kind = .chapter
        case 4: r.kind = .paper
        case 5: r.kind = .thesis
        case 13: r.kind = .patent
        case 16: r.kind = .web
        default: r.kind = .misc
        }
        switch r.kind {
        case .chapter: r.container = volume         // the book's title
        case .thesis, .patent: break
        case .newspaper: r.container = journal
        default:
            r.container = journal
            (r.volume, r.issue) = volumeAndIssue(volume)
        }
        if [.book, .chapter, .paper].contains(r.kind) { r.edition = clean(i.user2) }
        if r.kind == .thesis { r.degree = clean(i.user2) }

        let urls = i.url.split(whereSeparator: \.isWhitespace).map(String.init)
        let resolver = /^(?:https?:\/\/(?:dx\.)?doi\.org\/|doi:\s*)(?=10\.)/.ignoresCase()
        r.doi = i.doi.trimmingCharacters(in: .whitespacesAndNewlines).replacing(resolver, with: "")
        if r.doi.isEmpty, let u = urls.first(where: { $0.firstMatch(of: resolver) != nil }) { r.doi = u.replacing(resolver, with: "").removingPercentEncoding ?? "" }
        if !r.doi.hasPrefix("10.") || r.doi.contains(where: { $0.isWhitespace || "{}".contains($0) }) { r.doi = "" }
        // A link to the DOI's resolver says nothing new.
        r.url = urls.first { !(r.doi.count > 0 && $0.firstMatch(of: resolver) != nil) && URL(string: $0)?.scheme != nil && !$0.contains(where: { "{}\\".contains($0) }) } ?? ""
        r.isbn = i.isbn.split(whereSeparator: { $0.isWhitespace || $0 == "," || $0 == ";" }).first { $0.filter(\.isNumber).count >= 8 }.map(String.init) ?? ""
        // Bookends keeps a journal's ISSN in the same field.
        if r.isbn.wholeMatch(of: /\d{4}-?\d{3}[\dXx]/) != nil { (r.issn, r.isbn) = (r.isbn, "") }
        return r
    }

    /// One name per line, "Last, First"; a name without a first part can end in a comma.
    private static func names(_ s: String) -> [String] {
        s.split(whereSeparator: \.isNewline).map { clean(String($0)).trimmingCharacters(in: CharacterSet(charactersIn: ", ")) }.filter { !$0.isEmpty }
    }

    /// "39(24)" is volume 39, issue 24; publishers' "n/a(n/a)" is neither.
    static func volumeAndIssue(_ s: String) -> (String, String) {
        func known(_ p: Substring) -> String {
            let t = p.trimmingCharacters(in: .whitespaces)
            return ["n/a", "0"].contains(t.lowercased()) ? "" : t
        }
        guard let m = s.firstMatch(of: /^([^()]*)\(([^()]*)\)/) else { return (known(s[...]), "") }
        return (known(m.1), known(m.2))
    }

    /// "2016 2016/12/23/", "2018 Jan 08", "2002 2002/02//" or just a year.
    static func date(_ s: String) -> (String?, Int?, Int?) {
        guard let year = s.firstMatch(of: /\b\d{4}(?!\d)/).map({ String($0.output) }) else { return (nil, nil, nil) }
        var month: Int?, day: Int?
        if let m = s.firstMatch(of: /\d{4}[\/-](\d{1,2})(?:[\/-](\d{1,2}))?/) {
            month = Int(m.1); day = m.2.flatMap { Int($0) }
        } else if let m = s.firstMatch(of: /\b(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\.?(?:\s+(\d{1,2})(?!\d))?/.ignoresCase()) {
            month = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"].firstIndex(of: m.1.lowercased()).map { $0 + 1 }
            day = m.2.flatMap { Int($0) }
        }
        guard let mm = month, (1...12).contains(mm) else { return (year, nil, nil) }
        let days = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][mm - 1]
        return (year, mm, day.flatMap { (1...days).contains($0) ? $0 : nil })
    }

    /// One line of plain text: super- and subscripts (`<sup>2</sup>`, `^2^`, `~2~`) as Unicode where it has them,
    /// other tags dropped, HTML entities decoded.
    static func clean(_ raw: String) -> String {
        var s = raw
        if s.contains("<") {
            s = s.replacing(/\s*<sup>\s*(.*?)\s*<\/sup>/.ignoresCase()) { script($0.1, superscripts) }
                .replacing(/\s*<sub>\s*(.*?)\s*<\/sub>/.ignoresCase()) { script($0.1, subscripts) }
                .replacing(/\(\s+(?=<[a-z]+>)/.ignoresCase(), with: "(")                 // "poly( <i>N</i> -isopropyl…"
                .replacing(/(<\/[a-z]+>)\s+(?=[-,.;:)\u{2010}-\u{2015}])/.ignoresCase()) { String($0.1) }
                .replacing(/<\/?(?:i|b|u|em|strong|span|scp|italic|bold)(?:\s[^<>]*)?>/.ignoresCase(), with: "")
        }
        s = s.replacing(/\^([^\^\s]{1,12})\^/) { script($0.1, superscripts) }.replacing(/~([^~\s]{1,12})~/) { script($0.1, subscripts) }
        if s.contains("&") {
            s = s.replacing(/&#(x[0-9a-f]+|[0-9]+);/.ignoresCase()) { m in
                let v = m.1.lowercased().hasPrefix("x") ? UInt32(m.1.dropFirst(), radix: 16) : UInt32(m.1)
                return v.flatMap(Unicode.Scalar.init).map { String($0) } ?? String(m.0)
            }
            for (entity, c) in [("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&apos;", "'"), ("&nbsp;", " "), ("&amp;", "&")] { s = s.replacingOccurrences(of: entity, with: c) }
        }
        s = s.replacing(/-{2,3}/) { $0.output.count == 2 ? "\u{2013}" : "\u{2014}" }       // as BibTeX reads them
        let printable = s.unicodeScalars.map { $0.properties.generalCategory == .control ? " " : Character($0) }
        return String(printable).split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private static let superscripts = Dictionary(uniqueKeysWithValues: zip("0123456789+-\u{2212}=()n", "\u{2070}\u{B9}\u{B2}\u{B3}\u{2074}\u{2075}\u{2076}\u{2077}\u{2078}\u{2079}\u{207A}\u{207B}\u{207B}\u{207C}\u{207D}\u{207E}\u{207F}"))
    private static let subscripts = Dictionary(uniqueKeysWithValues: zip("0123456789+-\u{2212}=()", "\u{2080}\u{2081}\u{2082}\u{2083}\u{2084}\u{2085}\u{2086}\u{2087}\u{2088}\u{2089}\u{208A}\u{208B}\u{208B}\u{208C}\u{208D}\u{208E}"))

    private static func script(_ s: Substring, _ map: [Character: Character]) -> String {
        s.allSatisfy { map[$0] != nil } ? String(s.map { map[$0]! }) : String(s)
    }

    /// `s` escaped, with words like "NMR", "pH" or "Ga=Sb" in braces: both formats then keep their case in styles that change it.
    private static func protected(_ s: String, escape: (String) -> String) -> String {
        var out = "", rest = s.startIndex
        for m in s.matches(of: /[\p{L}\p{N}=\u{2261}]+/) where m.output.dropFirst().contains(where: \.isUppercase) {
            out += escape(String(s[rest..<m.range.lowerBound])) + "{" + escape(String(m.output)) + "}"
            rest = m.range.upperBound
        }
        return out + escape(String(s[rest...]))
    }

    // MARK: BibTeX

    static func bibtex(_ r: Reference) -> BibTeXEntry {
        var fields: [BibTeXEntry.Field] = []
        func add(_ name: String, _ value: String, raw: Bool = false) { if !value.isEmpty { fields.append(.init(name: name, value: value, isRaw: raw)) } }
        // A name without a comma is an institution or a mononym; braces keep it in one piece.
        func people(_ n: [String]) -> String {
            n.map { let t = tex($0); return !$0.contains(",") || $0.filter { $0 == "," }.count > 2 || $0.contains(" and ") ? "{\(t)}" : t }.joined(separator: " and ")
        }
        let type = switch r.kind {
        case .article, .newspaper: "article"
        case .book: "book"
        case .chapter: "incollection"
        case .paper: "inproceedings"
        case .thesis: r.degree.lowercased().hasPrefix("m") ? "mastersthesis" : "phdthesis"
        case .patent: "patent"
        case .web: "online"
        case .misc: "misc"
        }
        add("author", people(r.authors))
        add("editor", people(r.editors))
        add("title", protected(r.title, escape: tex))
        switch r.kind {
        case .article, .newspaper: add("journal", tex(r.container))
        case .chapter, .paper: add("booktitle", protected(r.container, escape: tex))
        case .book: add("series", tex(r.container))
        default: add("howpublished", tex(r.container))
        }
        add("year", r.year ?? "")
        add("month", r.month.map(String.init) ?? "", raw: true)
        add("volume", tex(r.volume))
        add("number", tex(r.kind == .patent ? r.publisher : r.issue))
        add("pages", tex(r.pages.replacing(/^(\w+)-(\w+)$/) { "\($0.1)--\($0.2)" }))
        add("edition", tex(r.edition))
        if r.kind != .patent { add(r.kind == .thesis ? "school" : "publisher", tex(r.publisher)) }
        if !isArticle(r) { add("address", tex(r.location)) }
        add("doi", r.doi)
        add("isbn", tex(r.isbn))
        add("issn", tex(r.issn))
        add("url", r.url)
        return BibTeXEntry(type: type, key: r.key, fields: fields)
    }

    /// Importers put the first author's postal address into an article's location.
    private static func isArticle(_ r: Reference) -> Bool { r.kind == .article || r.kind == .newspaper }

    private static func tex(_ s: String) -> String {
        s.map { c in
            switch c {
            case "&", "%", "#", "_", "$", "{", "}": "\\\(c)"
            case "\\": "\\textbackslash{}"
            case "^": "\\textasciicircum{}"
            case "~": "\\textasciitilde{}"
            default: String(c)
            }
        }.joined()
    }

    // MARK: Hayagriva

    static func yaml(_ r: Reference) -> String {
        var lines = [yamlKey(r.key) + ":"]
        func add(_ name: String, _ value: String, _ indent: Int = 2) {
            if !value.isEmpty { lines.append(String(repeating: " ", count: indent) + name + ": " + value) }
        }
        func text(_ s: String) -> String { s.isEmpty ? "" : quoted(chunks(s)) }
        func title(_ s: String) -> String { s.isEmpty ? "" : quoted(protected(s, escape: chunks)) }
        func plain(_ s: String) -> String { s.isEmpty ? "" : quoted(s) }
        func people(_ name: String, _ list: [String], _ indent: Int = 2) {
            guard !list.isEmpty else { return }
            let pad = String(repeating: " ", count: indent)
            lines.append(pad + name + ":")
            for p in list { lines.append(pad + "  - " + ((1...2).contains(p.filter { $0 == "," }.count) ? quoted(p) : "name: " + quoted(p))) }
        }
        let (type, parent): (String, String?) = switch r.kind {
        case .article: ("article", "periodical")
        case .newspaper: ("article", "newspaper")
        case .book: ("book", nil)
        case .chapter: ("anthos", "anthology")          // as hayagriva reads BibTeX's @incollection and @inproceedings
        case .paper: ("article", "proceedings")
        case .thesis: ("thesis", nil)
        case .patent: ("patent", nil)
        case .web: ("web", nil)
        case .misc: ("misc", nil)
        }
        let inParent = parent != nil
        add("type", type)
        add("title", title(r.title))
        people("author", r.authors)
        if !inParent { people("editor", r.editors) }
        if let y = r.year {
            let parts = [y] + [r.month, r.month == nil ? nil : r.day].compactMap { $0.map { String(format: "%02d", $0) } }
            add("date", quoted(parts.joined(separator: "-")))
        }
        add("page-range", plain(r.pages))
        if r.kind == .thesis { add("genre", text(r.degree)) }
        if !inParent {
            add("volume", plain(r.volume)); add("issue", plain(r.issue)); add("edition", plain(r.edition))
            if r.kind != .patent { publisher(2) }
        }
        let serial = [("doi", r.doi), ("isbn", r.isbn), ("issn", r.issn), ("serial", r.kind == .patent ? r.publisher : "")].filter { !$0.1.isEmpty }
        if !serial.isEmpty {
            lines.append("  serial-number:")
            for (name, value) in serial { add(name, quoted(value), 4) }
        }
        add("url", plain(r.url))
        if let parent {
            lines.append("  parent:")
            add("type", parent, 4)
            add("title", isArticle(r) ? text(r.container) : title(r.container), 4)
            people("editor", r.editors, 4)
            add("volume", plain(r.volume), 4); add("issue", plain(r.issue), 4); add("edition", plain(r.edition), 4)
            publisher(4)
        } else if !r.container.isEmpty {
            lines.append("  parent:")
            add("type", r.kind == .book ? "book" : "misc", 4)
            add("title", text(r.container), 4)
        }
        func publisher(_ indent: Int) {
            let place = isArticle(r) ? "" : r.location
            guard !r.publisher.isEmpty || !place.isEmpty else { return }
            if place.isEmpty { add("publisher", text(r.publisher), indent); return }
            lines.append(String(repeating: " ", count: indent) + "publisher:")
            add("name", text(r.publisher), indent + 2)
            add("location", text(place), indent + 2)
        }
        return lines.joined(separator: "\n")
    }

    /// Bare where YAML reads it as text, so completion and jumps find it like a hand-written one; `2009` needs quotes.
    private static func yamlKey(_ k: String) -> String {
        let special = ["null", "true", "false", "yes", "no", "on", "off", "y", "n"].contains(k.lowercased())
        return k.wholeMatch(of: /\p{L}[\p{L}\p{N}_:.\-]*/) != nil && !special ? k : quoted(k)
    }

    /// Hayagriva's own escapes: braces keep case, dollar signs are math.
    private static func chunks(_ s: String) -> String { s.map { "\\{}$".contains($0) ? "\\\($0)" : String($0) }.joined() }

    /// A double-quoted YAML string; `clean` already removed control characters.
    private static func quoted(_ s: String) -> String { "\"" + s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\"" }
}
