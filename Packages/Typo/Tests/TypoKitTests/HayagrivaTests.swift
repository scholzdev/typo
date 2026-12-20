import Foundation
import Testing
import TypoTestSupport
@testable import TypoKit
@testable import TypstEngine

@MainActor struct HayagrivaTests {
    static let yaml = """
    # kept by hand
    harry:
      type: Book
      title: Harry Potter and the {Order} of the Phoenix
      author: Rowling, J. K.
      date: 2003-06-21
      volume: 5
      publisher: {name: Bloomsbury, location: London}
      page-total: 768
    vortex:
      type: article
      title: {value: Structure of a Vortex, short: Vortex}
      author: ["Gross, E. P.", {name: Beethoven, given-name: Ludwig, prefix: van}]
      affiliated:
        - {role: translator, names: "Doe, Jane"}
      date: 1961
      page-range: 454-477
      url: {value: "https://example.org/a", date: 2020-01-02}
      serial-number: {doi: 10.1007/BF02731494, issn: 1234-5678}
      parent:
        type: periodical
        title: Il Nuovo Cimento
        volume: 20
        issue: 3
    """

    @Test func readsEveryFieldInOrder() {
        let r = Hayagriva.entries(in: Self.yaml)
        #expect(r.error == nil)
        #expect(r.entries.map(\.key) == ["harry", "vortex"] && r.entries.map(\.type) == ["book", "article"])
        func lines(_ e: BibTeXEntry?) -> [String] { e?.fields.map { "\($0.name): \($0.value)" } ?? [] }
        #expect(lines(r.entries.first) == ["title: Harry Potter and the {Order} of the Phoenix", "author: Rowling, J. K.", "date: 2003-06-21",
                                           "publisher: Bloomsbury", "publisher location: London", "volume: 5", "page-total: 768"])
        #expect(lines(r.entries.last) == ["title: Structure of a Vortex", "title short: Vortex", "author: Gross, E. P. and van Beethoven, Ludwig", "date: 1961",
                                          "translator: Doe, Jane", "page-range: 454-477", "url: https://example.org/a", "url date: 2020-01-02",
                                          "doi: 10.1007/BF02731494", "issn: 1234-5678",
                                          "parent type: periodical", "parent title: Il Nuovo Cimento", "parent issue: 3", "parent volume: 20"])
    }

    @Test func otherYAMLIsNoBibliography() async throws {
        let config = "services:\n  web:\n    image: nginx\n    type: article\nversion: 3\n"
        let (p, _) = try await TestEnv.project(files: ["main.typ": "= x\n", "refs.yml": Self.yaml, "config.yaml": config, "empty.yml": "", "refs.bib": "@book{a, title = {T}}\n"])
        var forms: Set<String> = [], readOnly: Set<String> = []
        for f in p.allFiles {
            let b = try await p.open(f)
            if b.hasBibliographyForm { forms.insert(f.raw); if b.isFormReadOnly { readOnly.insert(f.raw) } }
        }
        #expect(forms == ["refs.yml", "refs.bib"] && readOnly == ["refs.yml"])
        #expect(Hayagriva.entries(in: config).error != nil)
    }

    @Test func openingAndRenamingShowTheForm() async throws {
        let (p, _) = try await TestEnv.project(files: ["main.typ": "= x\n", "refs.yml": Self.yaml, "refs.txt": Self.yaml])
        let b = try await p.open(RelPath("refs.yml")!)
        #expect(b.hasBibliographyForm && b.bibliographyEntries.entries.count == 2)
        // Parsed once: neither showing the file nor its form parses the same text again.
        let revision = p.hayagrivaRevision
        await b.updateHayagriva()
        await b.updateBibliographyEntries()
        #expect(p.hayagrivaRevision == revision)
        let t = try await p.open(RelPath("refs.txt")!)
        #expect(!t.hasBibliographyForm)
        try await p.rename(RelPath("refs.txt")!, to: "more.yml")
        await t.updateHayagriva()
        #expect(t.hasBibliographyForm && t.bibliographyEntries.entries.count == 2)
        try await p.rename(RelPath("more.yml")!, to: "more.txt")
        #expect(!t.hasBibliographyForm)
    }

    @Test func typingAFirstEntryKeepsTheEditorUntilTheFileIsShownAgain() async throws {
        let (p, _) = try await TestEnv.project(files: ["main.typ": "= x\n", "refs.yml": ""])
        let b = try await p.open(RelPath("refs.yml")!)
        b.apply([Replacement(range: NSRange(location: 0, length: 0), text: Self.yaml)])
        await b.updateBibliographyEntries()
        #expect(!b.hasBibliographyForm && b.bibliographyEntries.entries.count == 2)
        await b.updateHayagriva()
        #expect(b.hasBibliographyForm)
        b.apply([Replacement(range: NSRange(location: 0, length: 0), text: "x: [\n")])
        await b.updateBibliographyEntries()
        #expect(b.bibliographyEntries.entries.isEmpty && b.bibliographyEntries.error != nil)
    }
}
