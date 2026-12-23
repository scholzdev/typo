import Foundation
import Testing
@testable import TypoKit

@Suite struct MainFileTests {
    private func candidates(_ files: [String]) throws -> [String] {
        let root = FileManager.default.temporaryDirectory.appending(path: "typo-main-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        for f in files {
            let url = root.appending(path: f)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data().write(to: url)
        }
        return MainFile.candidates(in: root).map(\.raw)
    }

    @Test func theTopLevelWins() throws {
        #expect(try candidates(["b.typ", "a.typ", "chapters/main.typ"]) == ["a.typ"])
        #expect(try candidates(["a.typ", "main.typ"]) == ["main.typ"])
    }

    @Test func everyDocumentFolderIsOfferedOnce() throws {
        #expect(try candidates(["refs.bib", "main-text/main.typ", "main-text/template.typ", "main-text/figures/plot.typ",
                                "parts/si/supplement.typ", "data/table.csv", ".hidden/x.typ"]) == ["main-text/main.typ", "parts/si/supplement.typ"])
    }

    @Test func aFolderWithoutTypstFilesHasNone() throws { #expect(try candidates(["notes/readme.md"]).isEmpty) }
}
