import Foundation
import Testing
import TypoTestSupport
@testable import TypoKit
@testable import TypstEngine

@Suite struct LineIndexTests {
    /// What the hints list computed before: one more than the line breaks before the offset.
    static func scanned(_ text: NSString, _ offset: Int) -> Int {
        var line = 1
        for i in 0..<min(offset, text.length) where text.character(at: i) == 10 { line += 1 }
        return line
    }

    @Test func agreesWithCountingLineBreaks() {
        for text in ["", "a", "\n", "\n\n", "ab\ncd\n", "a\n\nb", "é\n😀\nx\n"] as [NSString] {
            let index = LineIndex(text)
            for offset in 0...text.length + 2 {
                #expect(index.line(at: offset) == Self.scanned(text, offset), "\(text) @ \(offset)")
            }
        }
    }

    @Test func aLineBreakBelongsToTheLineItEnds() {
        let index = LineIndex("ab\ncd")
        #expect(index.line(at: 2) == 1 && index.line(at: 3) == 2)
    }

    @Test @MainActor func aBufferFollowsItsEdits() async throws {
        let (p, _) = try await TestEnv.project(files: ["main.typ": "a\nb\nc\n"])
        let b = try #require(p.buffer(for: RelPath("main.typ")!))
        #expect(b.line(at: 4) == 3)
        replace(b, NSRange(location: 0, length: 0), with: "x\ny\n")
        #expect(b.line(at: 4) == 3 && b.line(at: 8) == 5)
        replace(b, NSRange(location: 0, length: 1), with: "\n")      // same length, one more line break
        #expect(b.line(at: 4) == 4 && b.line(at: 8) == 6)
    }
}
