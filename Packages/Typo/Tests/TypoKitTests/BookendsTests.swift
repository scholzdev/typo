import Foundation
import Testing
import TypoTestSupport
@testable import TypoKit
@testable import TypstEngine

/// A Bookends library in memory that answers like the script; nothing reaches the app.
private final class BookendsStub: @unchecked Sendable {
    private let lock = NSLock()
    private var _requests: [BookendsRequest] = [], _items: [BookendsItem], _modified = 1.0
    var trashed: Set<String> = []
    var failure: String?
    var requests: [BookendsRequest.Command] { lock.withLock { _requests.map(\.command) } }

    init(_ items: [BookendsItem]) { _items = items }

    func edit(_ change: (inout [BookendsItem]) -> Void) { lock.withLock { change(&_items); _modified += 1 } }

    var transport: BookendsTransport {
        { [self] q in
            try lock.withLock {
                _requests.append(q)
                if let failure { return try JSONSerialization.data(withJSONObject: ["error": failure]) }
                let ids = _items.map(\.id), trash = _items.map { trashed.contains($0.id) }
                if q.command == .stamp {
                    return try JSONSerialization.data(withJSONObject: ["id": ids, "modified": ids.map { _ in _modified }, "intrash": trash])
                }
                func all(_ p: KeyPath<BookendsItem, String>) -> [String] { _items.map { $0[keyPath: p] } }
                let text = ["citekey": all(\.citekey), "title": all(\.title), "authors": all(\.authors), "editors": all(\.editors), "journal": all(\.journal),
                            "volume": all(\.volume), "pages": all(\.pages), "publicationDateString": all(\.date), "publisher": all(\.publisher),
                            "location": all(\.location), "url": all(\.url), "doi": all(\.doi), "isbn": all(\.isbn), "user2": all(\.user2)]
                return try JSONSerialization.data(withJSONObject: ["id": ids, "idAfter": ids, "type": _items.map(\.type), "intrash": trash, "text": text])
            }
        }
    }
}

private let article = BookendsItem(id: "2", type: 9, citekey: "smith2020", title: "NMR of CO<sub>2</sub> & the Zn^2+^ ion", authors: "Smith, Ann\nde Vries, Bo",
                                   journal: "J. Test", volume: "39(24)", pages: "10-20", date: "2020 2020/12/03/", doi: "https://doi.org/10.1/a_b")
private let chapter = BookendsItem(id: "10", type: 3, citekey: "jones2016", title: "Films", authors: "Jones, Bob", editors: "Roth, Connie",
                                   volume: "Polymer Glasses", pages: "205-242", date: "2016", publisher: "CRC Press", location: "Boca Raton")

private func parse(_ items: [BookendsItem], _ format: BookendsFormat) -> BibFile {
    BibliographyFile.parse(RelPath("refs." + format.fileExtension)!, text: BookendsExport.file(items, format: format).text)
}

@Suite struct BookendsExportTests {
    @Test func bibtexFields() throws {
        let e = try #require(BibTeX.entries(in: BookendsExport.file([article], format: .bibtex).text).first)
        #expect(e.type == "article" && e.key == "smith2020")
        #expect(e.value("title") == "{NMR} of {CO₂} \\& the Zn²⁺ ion")
        #expect(e.value("author") == "Smith, Ann and de Vries, Bo")
        #expect(e.value("volume") == "39" && e.value("number") == "24" && e.value("pages") == "10--20")
        #expect(e.value("year") == "2020" && e.value("month") == "12" && e.value("doi") == "10.1/a_b")
        #expect(BookendsExport.file([BookendsItem(citekey: "g", title: "A Ga=Sb Double Bond")], format: .hayagriva).text.contains(#""A {Ga=Sb} Double Bond""#))
        let c = try #require(BibTeX.entries(in: BookendsExport.file([chapter], format: .bibtex).text).first)
        #expect(c.type == "incollection" && c.value("booktitle") == "Polymer Glasses" && c.value("volume") == nil)
    }

    @Test func hayagrivaText() {
        #expect(BookendsExport.file([chapter], format: .hayagriva).text == """
        # \(BookendsExport.header)

        jones2016:
          type: anthos
          title: "Films"
          author:
            - "Jones, Bob"
          date: "2016"
          page-range: "205-242"
          parent:
            type: anthology
            title: "Polymer Glasses"
            editor:
              - "Roth, Connie"
            publisher:
              name: "CRC Press"
              location: "Boca Raton"

        """)
        let text = BookendsExport.file([article], format: .hayagriva).text
        #expect(text.contains(#"title: "{NMR} of {CO₂} & the Zn²⁺ ion""#) && text.contains(#"date: "2020-12-03""#) && text.contains(#"doi: "10.1/a_b""#))
    }

    /// Typst rejects the whole file for one bad entry, so each of these must survive in both formats.
    @Test(arguments: BookendsFormat.allCases) func awkwardReferencesParse(_ format: BookendsFormat) {
        let items = (0...16).map { BookendsItem(id: "\($0)", type: $0, citekey: "t\($0)", title: "T", authors: "A, B", editors: "C, D", journal: "J", volume: "V", date: "2001", publisher: "P", location: "L", user2: "2") } + [
            BookendsItem(id: "20", citekey: "braces", title: "a } b { c \\ d $x$ 50% #1 _y_ \"q\" ~ ^ : @z", authors: "O'Neil, {X}\nA & B, Inc., of C, D, and E\nCotton\nRock and Roll Society", journal: "{"),
            BookendsItem(id: "21", citekey: "date", title: "T", date: "2019 2019/13/45"),
            BookendsItem(id: "22", citekey: "url", title: "T", url: "https://a.b/c%2Fd?e=1#f\nhttps://second"),
            BookendsItem(id: "23", citekey: "bare"),
            BookendsItem(id: "24", citekey: "2009", title: "T"), BookendsItem(id: "25", citekey: "true", title: "T"),
            BookendsItem(id: "26", citekey: "pages", title: "T", pages: "48:1-48:30"),
        ]
        let parsed = parse(items, format)
        #expect(parsed.error == nil)
        #expect(Set(parsed.entries.map(\.key)) == Set(items.map(\.citekey)))
    }

    @Test(arguments: BookendsFormat.allCases) func keysAreUniqueAndCitable(_ format: BookendsFormat) {
        let items = [BookendsItem(id: "1", title: "No key", authors: "Smith, Ann", date: "2020"),         // generated, but smith2020 is taken below
                     BookendsItem(id: "2", citekey: "smith2020", title: "Own key"),
                     BookendsItem(id: "3", citekey: "dup", title: "First"), BookendsItem(id: "4", citekey: "dup", title: "Second"),
                     BookendsItem(id: "5", citekey: "k. m\u{FC}ller+/-2013", title: "Odd"),
                     BookendsItem(id: "6", title: "!!!"), BookendsItem(id: "7")]
        #expect(BookendsExport.references(items).refs.map(\.key) == ["smith2020a", "smith2020", "dup", "dupa", "k.m\u{FC}ller-2013", "bookends6"])
        #expect(parse(items, format).error == nil)
    }

    @Test func keysStayWithTheirReferences() {
        func item(_ id: String, _ key: String = "smith2020") -> BookendsItem { BookendsItem(id: id, citekey: key, title: "T", authors: "Smith, Ann", date: "2020") }
        var known: BookendsKeys = [:]
        func sync(_ items: BookendsItem...) -> [String] {
            let r = BookendsExport.references(items, known: known)
            known = r.keys
            return r.refs.map(\.key)
        }
        #expect(sync(item("1"), item("2"), item("3", "")) == ["smith2020", "smith2020a", "smith2020b"])
        #expect(sync(item("3", ""), item("2"), item("1")) == ["smith2020b", "smith2020a", "smith2020"])
        #expect(sync(item("2"), item("3", "")) == ["smith2020a", "smith2020b"])
        // Generated keys avoid the key of the reference that is gone; it gets it back.
        #expect(sync(item("2"), item("4", "")) == ["smith2020a", "smith2020c"])
        #expect(sync(item("1"), item("2"), item("3", "")) == ["smith2020", "smith2020a", "smith2020b"])
        // A key given in Bookends may reuse one that is free, and then keeps it.
        #expect(sync(item("2"), item("5")) == ["smith2020a", "smith2020"])
        #expect(sync(item("1"), item("2"), item("5")) == ["smith2020d", "smith2020a", "smith2020"])
        // Another key in Bookends is what the user wants to cite from now on.
        #expect(sync(item("1"), item("2", "other"), item("5")) == ["smith2020d", "other", "smith2020"])
    }

    @Test func manyDuplicatesGetNumbers() {
        let keys = BookendsExport.references((1...29).map { BookendsItem(id: "\($0)", citekey: "dup", title: "T") }).refs.map(\.key)
        #expect(keys.suffix(3) == ["dupz", "dup-2", "dup-3"] && Set(keys).count == 29)
    }

    @Test func cleansDatesVolumesAndLinks() {
        func d(_ s: String) -> [String?] { let r = BookendsExport.date(s); return [r.0, r.1.map(String.init), r.2.map(String.init)] }
        #expect(d("2018 Jan 08") == ["2018", "1", "8"] && d("2002 2002/02//") == ["2002", "2", nil] && d("2017 2017") == ["2017", nil, nil] && d("in press") == [nil, nil, nil])
        #expect(BookendsExport.volumeAndIssue("30(4-5)") == ("30", "4-5") && BookendsExport.volumeAndIssue("(11)") == ("", "11") && BookendsExport.volumeAndIssue("n/a(n/a)") == ("", ""))
        #expect(BookendsExport.clean("poly( <i>N</i> -iso) in the 21 <sup>st</sup> Ch&#x27;orti&#x27;") == "poly(N-iso) in the 21st Ch'orti'")
        let r = BookendsExport.reference(BookendsItem(authors: "Markets, \nLee, Ann", pages: "1\u{2013}7", url: "https://doi.org/10.1/x\nhttps://pub.org/x", isbn: "0024-9297"))
        #expect(r.doi == "10.1/x" && r.url == "https://pub.org/x" && r.issn == "0024-9297" && r.isbn.isEmpty)
        #expect(r.authors == ["Markets", "Lee, Ann"] && r.pages == "1-7")
    }
}

@Suite(.serialized) @MainActor struct BookendsSyncTests {
    private func rel(_ s: String) -> RelPath { RelPath(s)! }
    private func text(_ root: URL, _ path: String) throws -> String { try String(contentsOf: root.appending(path: path), encoding: .utf8) }

    @Test(arguments: ["refs.bib", "refs.yml"]) func fillsTheFileAndReadsAgainOnlyAfterAChange(_ file: String) async throws {
        let (p, root) = try await TestEnv.project(files: ["main.typ": "= Hi\n"])
        defer { p.disconnectBookends() }
        let stub = BookendsStub([chapter, article])
        stub.trashed = ["10"]
        await p.connectBookends(BookendsLink(library: "L.bdb", group: nil, target: rel(file)))
        await p.syncBookends(transport: stub.transport)
        #expect(p.bookendsError == nil && p.bookendsLink?.entryCount == 1)
        #expect(BibliographyFile.parse(rel(file), text: try text(root, file)).entries.map(\.key) == ["smith2020"])
        await p.syncBookends(transport: stub.transport)
        #expect(stub.requests == [.stamp, .items, .stamp])
        // A target changed outside Typo is rewritten although the library is the same.
        try "stray\n".write(to: root.appending(path: file), atomically: true, encoding: .utf8)
        await p.syncBookends(transport: stub.transport)
        #expect(stub.requests.last == .items)
        #expect(try text(root, file).contains("smith2020"))
        stub.edit { $0[1].citekey = "smith2021" }
        await p.syncBookends(transport: stub.transport)
        #expect(try text(root, file).contains("smith2021"))
        #expect(BookendsLinkStore(p.id, defaults: TestEnv.defaults).load()?.target == rel(file))
    }

    @Test func keysSurviveDeletionAndReconnecting() async throws {
        let (p, root) = try await TestEnv.project(files: ["main.typ": "= Hi\n"])
        defer { p.disconnectBookends() }
        var second = article
        second.id = "3"; second.title = "Second"
        let stub = BookendsStub([article, second])
        await p.connectBookends(BookendsLink(library: "L.bdb", group: nil, target: rel("refs.bib")))
        await p.syncBookends(transport: stub.transport)
        stub.edit { $0.removeFirst() }
        await p.syncBookends(transport: stub.transport)
        #expect(BibTeX.entries(in: try text(root, "refs.bib")).map(\.key) == ["smith2020a"])
        p.disconnectBookends()
        await p.connectBookends(BookendsLink(library: "L.bdb", group: nil, target: rel("refs.yml")))
        await p.syncBookends(transport: stub.transport)
        #expect(Hayagriva.entries(in: try text(root, "refs.yml")).entries.map(\.key) == ["smith2020a"])
    }

    @Test func aSyncWaitsForTheRunningOne() async throws {
        let (p, root) = try await TestEnv.project(files: ["main.typ": "= Hi\n"])
        defer { p.disconnectBookends() }
        let stub = BookendsStub([article]), (gate, open) = AsyncStream<Void>.makeStream()
        await p.connectBookends(BookendsLink(library: "L.bdb", group: nil, target: rel("old.bib")))
        let running = Task { await p.syncBookends { for await _ in gate {}; return try await stub.transport($0) } }
        while !p.bookendsSyncing { await Task.yield() }
        await p.connectBookends(BookendsLink(library: "L.bdb", group: nil, target: rel("new.bib")))
        let waiting = (0..<2).map { _ in Task { await p.syncBookends(transport: stub.transport) } }
        for _ in 0..<20 { await Task.yield() }
        #expect(stub.requests.isEmpty && p.bookendsSyncing)
        open.finish()
        for t in [running] + waiting { await t.value }
        #expect(try text(root, "new.bib").contains("smith2020") && p.bookendsLink?.lastSynced != nil)
        #expect(!p.exists(rel("old.bib")) && !p.bookendsSyncing)
    }

    @Test(arguments: BookendsFormat.allCases) func typstCitesFromTheFile(_ format: BookendsFormat) async throws {
        let file = BookendsExport.file([chapter, article, BookendsItem(id: "11", citekey: "smith2020", title: "Same key")], format: format)
        let name = "refs." + format.fileExtension
        let (p, _) = try await TestEnv.project(files: ["main.typ": "@smith2020 @smith2020a @jones2016\n#bibliography(\"\(name)\")\n", name: file.text])
        #expect(try await p.exportPageCount() == 1)
    }

    @Test func managedFileIsReadOnlyAndOneManagerWins() async throws {
        let (p, _) = try await TestEnv.project(files: ["main.typ": "= Hi\n", "refs.bib": ""])
        defer { p.disconnectBookends(); p.disconnectZotero() }
        let b = try await p.open(rel("refs.bib"))
        await p.connectZotero(ZoteroLink(source: .local, userID: "0", collection: nil, target: rel("refs.bib")))
        await p.connectBookends(BookendsLink(library: "L.bdb", group: nil, target: rel("refs.bib")))
        #expect(p.zoteroLink == nil && b.isSynced)
        await p.connectZotero(ZoteroLink(source: .local, userID: "0", collection: nil, target: rel("refs.bib")))
        #expect(p.bookendsLink == nil && b.isSynced)
        p.disconnectZotero()
        #expect(!b.isSynced)
    }

    @Test func failuresKeepTheFile() async throws {
        let (p, root) = try await TestEnv.project(files: ["main.typ": "= Hi\n", "refs.bib": "@misc{old, title = {Old}}\n"])
        defer { p.disconnectBookends() }
        p.bookendsLink = BookendsLink(library: "L.bdb", group: nil, target: rel("refs.bib"))
        #expect(p.syncedBibliographies == [rel("refs.bib")])
        let stub = BookendsStub([article])
        stub.failure = "notRunning"
        await p.syncBookends(transport: stub.transport)
        #expect(p.bookendsError == BookendsError.notRunning.errorDescription)
        stub.failure = nil
        let b = try await p.open(rel("refs.bib"))
        type(b, "% mine\n", at: 0)
        await p.syncBookends(transport: stub.transport)
        #expect(p.bookendsError == BookendsError.unsavedChanges("refs.bib").errorDescription)
        #expect(try text(root, "refs.bib") == "@misc{old, title = {Old}}\n")
    }

    @Test func groupsAreNamedByTheirFolders() async throws {
        let json = #"[{"name":"L.bdb","groups":[{"id":"F","name":"F","children":["G"]},{"id":"G","name":"G","children":[]}]}]"#
        let libraries = try await BookendsClient { _ in Data(json.utf8) }.libraries()
        #expect(libraries.first?.groups == [BookendsGroup(id: "F", name: "F"), BookendsGroup(id: "G", name: "F \u{203A} G")])
    }

    @Test func scriptErrors() {
        #expect(BookendsScript.error(from: "execution error: Error: Not authorized to send Apple events to Bookends. (-1743)") == .notAllowed)
        #expect(BookendsScript.error(from: "execution error: Error: Error: Application can't be found. (-2700)") == .notInstalled)
    }
}
