import Testing
import Foundation
import TypoTestSupport
@testable import TypoKit
@testable import TypstEngine

@Suite struct CodeFormatTests {
    func applied(_ text: String, _ r: Replacement?) -> String {
        guard let r else { return text }
        return (text as NSString).replacingCharacters(in: r.range, with: r.text)
    }

    @Test func formatsDocument() {
        let t = "#let  x=( 1,2 )\n"
        #expect(applied(t, CodeFormat.edit(t)).contains("#let x = (1, 2)"))
    }

    @Test func syntaxErrorIsNil() { #expect(CodeFormat.edit("#let x = (1,\n") == nil) }

    @Test func formattedIsNil() { #expect(CodeFormat.edit("#let x = (1, 2)\n") == nil) }

    @Test func selectionOnlyTouchesNode() {
        let a = "#let  a=( 1,2 )", b = "#let  b=( 3,4 )"
        let t = a + "\n\n" + b + "\n"
        let loc = (t as NSString).range(of: "b=").location
        let out = applied(t, CodeFormat.edit(t, range: NSRange(location: loc, length: 1)))
        #expect(out.hasPrefix(a))
        #expect(out.contains("#let b = (3, 4)"))
    }

    @Test func optionsReachTypstyle() {
        func format(_ t: String, _ change: (inout TypstyleOptions) -> Void) -> String {
            var o = TypstyleOptions()
            change(&o)
            return applied(t, CodeFormat.edit(t, options: o))
        }
        let prose = "First one here. Second one there.\n"
        #expect(format(prose) { _ in } == prose)
        #expect(format(prose) { $0.wrap = .sentence } == "First one here.\nSecond one there.\n")
        #expect(format(prose) { $0.wrap = .fill; $0.width = 20 } == "First one here.\nSecond one there.\n")
        let code = "#{\n  f()\n\n\n\n  g()\n}\n"
        #expect(format(code) { _ in } == "#{\n  f()\n\n  g()\n}\n")
        #expect(format(code) { $0.blankLines = 2 } == "#{\n  f()\n\n\n  g()\n}\n")
        let imports = "#import \"a.typ\": z, b\n"
        #expect(format(imports) { _ in } == "#import \"a.typ\": b, z\n")
        #expect(format(imports) { $0.sortImports = false } == imports)
        #expect(format("a   b\n") { $0.collapseSpaces = true } == "a b\n")
    }

    @Test func replacementIsMinimal() throws {
        let t = "#let x = (1, 2)\n#let  y=( 1,2 )\n"
        let r = try #require(CodeFormat.edit(t))
        #expect(r.range.location > 0)
        #expect(applied(t, r).contains("#let y = (1, 2)"))
    }
}
