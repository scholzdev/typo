import Foundation

/// The Typst versions Typo carries: the one linked into this framework, and older ones as `typst-<version>.dylib`
/// in the app's Contents/Frameworks (bridge/typst-<version>/Cargo.toml).
public enum EngineVersions {
    /// The user's choice, read at launch. No value, or a version Typo no longer has, means the linked one.
    public static let choiceKey = "typstVersion"

    /// The version in use, as the engine itself reports it.
    public static var typst: String { Bridge.typstVersion }
    public static var linkedTypst: String { Bridge.linkedTypstVersion }
    public static let typstyle = "0.15.3"
    /// Fonts of the typst-assets crate (17 files, the same in every version Typo has).
    public static let embeddedFonts = (files: 17, families: "Libertinus Serif, New Computer Modern, New Computer Modern Math, DejaVu Sans Mono")

    /// Every version the user can pick, newest first.
    public static let available: [String] = {
        let names = libraryFolder.flatMap { try? FileManager.default.contentsOfDirectory(atPath: $0.path) } ?? []
        let older = names.compactMap { $0.wholeMatch(of: /typst-([0-9.]+)\.dylib/).map { String($0.1) } }
        return [linkedTypst] + older.sorted { $0.compare($1, options: .numeric) == .orderedDescending }
    }()

    /// Typo.app's, also for typo-mcp, whose main bundle is the app.
    private static var libraryFolder: URL? { Bundle.main.privateFrameworksURL }

    static var chosenLibrary: URL? {
        #if DEBUG
        // Runs the tests on another version: TYPO_TYPST_LIBRARY=$PWD/bridge/build/typst-0.15.0.dylib swift test
        if let path = ProcessInfo.processInfo.environment["TYPO_TYPST_LIBRARY"] { return URL(filePath: path) }
        #endif
        guard let version = UserDefaults.standard.string(forKey: choiceKey), version.wholeMatch(of: /[0-9.]+/) != nil else { return nil }
        return libraryFolder?.appending(path: "typst-\(version).dylib")   // missing: the engine stays the linked one
    }
}
