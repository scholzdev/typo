import AppKit
import SwiftUI

/// The `typo` command: a link in /usr/local/bin, which every shell searches, to the script in the app.
enum CommandLineTool {
    static let link = "/usr/local/bin/typo"
    static var script: String? { Bundle.main.path(forResource: "typo", ofType: nil) }
    private static var target: String? { try? FileManager.default.destinationOfSymbolicLink(atPath: link) }
    static var isInstalled: Bool { script != nil && target == script }

    /// Links the command and returns what went wrong; nil on success or when the user cancels the password prompt.
    @MainActor static func install() -> String? {
        guard let script else { return String(localized: "This build of Typo has no typo command.") }
        // macOS runs a downloaded app from a random read-only place until it is moved, and the link would break.
        guard !script.contains("/AppTranslocation/") else { return String(localized: "Move Typo to the Applications folder and open it from there first.") }
        // Only a link to some copy of this script is replaced, never another program of the same name.
        let taken = (try? FileManager.default.attributesOfItem(atPath: link)) != nil
        guard !taken || target?.hasSuffix(".app/Contents/Resources/typo") == true else { return String(localized: "\(link) belongs to another program.") }
        let source = """
            on run {source, target}
                do shell script "mkdir -p /usr/local/bin && ln -sfh " & quoted form of source & " " & quoted form of target with administrator privileges
            end run
            """
        let p = Process(), err = Pipe()
        p.executableURL = URL(filePath: "/usr/bin/osascript")
        p.arguments = ["-e", source, script, link]
        p.standardError = err
        do { try p.run() } catch { return error.localizedDescription }
        let said = String(decoding: err.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        p.waitUntilExit()
        return p.terminationStatus == 0 || said.contains("-128") ? nil : said
    }
}

/// Settings › Components: installs the command. The row looks like the page's others.
struct CommandLineSection: View {
    @State private var installed = CommandLineTool.isInstalled
    @State private var problem: String?

    var body: some View {
        Section("Command Line") {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "terminal").font(.title2).frame(width: 28).foregroundStyle(.secondary).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("The typo command")
                    Text("Opens a file or folder from the terminal: typo main.typ or typo . for the current folder. macOS asks for your password once.")
                        .font(.caption).foregroundStyle(.secondary)
                    if let problem { Text(problem).font(.caption).foregroundStyle(.red).textSelection(.enabled) }
                }
                Spacer()
                Button(installed ? "Installed" : "Install\u{2026}") {
                    problem = CommandLineTool.install()
                    installed = CommandLineTool.isInstalled
                }
                .disabled(installed)
            }
            .padding(.vertical, 2)
        }
    }
}
