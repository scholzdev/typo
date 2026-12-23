import AppKit
import SwiftUI
import TypoKit
import UniformTypeIdentifiers
import TypstEngine

extension UTType {
    static let typstSource = UTType(exportedAs: "me.florianscholz.typo.typst-source", conformingTo: .plainText)
}

@MainActor func showAlert(_ title: LocalizedStringResource, _ detail: LocalizedStringResource) {
    showAlert(title, verbatim: String(localized: detail))
}

/// For details that are already text: an error's description, a diagnostic from Typst.
@MainActor func showAlert(_ title: LocalizedStringResource, verbatim detail: String) {
    let a = NSAlert()
    a.messageText = String(localized: title)
    a.informativeText = detail
    a.runModal()
}

@MainActor func showAlert(_ title: LocalizedStringResource, _ error: any Error) {
    showAlert(title, verbatim: error.localizedDescription)
}

@MainActor func confirm(_ title: LocalizedStringResource, _ detail: LocalizedStringResource, ok: LocalizedStringResource, cancel: LocalizedStringResource = "Cancel", style: NSAlert.Style = .warning) -> Bool {
    confirm(title, verbatim: String(localized: detail), ok: ok, cancel: cancel, style: style)
}

@MainActor func confirm(_ title: LocalizedStringResource, verbatim detail: String, ok: LocalizedStringResource, cancel: LocalizedStringResource = "Cancel", style: NSAlert.Style = .warning) -> Bool {
    let a = NSAlert()
    a.alertStyle = style
    a.messageText = String(localized: title)
    a.informativeText = detail
    a.addButton(withTitle: String(localized: ok))
    a.addButton(withTitle: String(localized: cancel))
    return a.runModal() == .alertFirstButtonReturn
}

/// The only place that turns a picked folder or .typ file into a window.
@MainActor struct ProjectOpener {
    let recents: RecentProjects
    let openWindow: OpenWindowAction

    @discardableResult func choose(files: Bool = true, folders: Bool = true) -> Bool {
        let panel = NSOpenPanel()
        panel.canChooseFiles = files
        panel.canChooseDirectories = folders
        if files {
            // Another installed app (e.g. Typst itself) may own `.typ` under its own UTI, so `.typ` files never
            // conform to ours; accept every type registered for the extension. Folders must be listed explicitly
            // once a content-type filter is set, or they're greyed out too.
            let typ = UTType.types(tag: "typ", tagClass: .filenameExtension, conformingTo: nil)
            panel.allowedContentTypes = [.typstSource] + typ + (folders ? [.folder] : [])
        }
        panel.message = folders && files ? String(localized: "Choose a Typst project folder or a .typ file")
            : folders ? String(localized: "Choose a Typst project folder") : String(localized: "Choose a .typ file")
        guard panel.runModal() == .OK, let url = panel.url else { return false }
        return open(url)
    }

    @discardableResult func open(_ url: URL) -> Bool {
        let isDir = (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
        let path = url.standardizedFileURL.path
        // A file belongs to the innermost project it was opened in before, so that its imports from `../` still resolve.
        let known = isDir ? nil : recents.records.map(\.rootPath).filter { path.hasPrefix($0 + "/") }.max { $0.count < $1.count }
        let root = isDir ? url : known.map { URL(filePath: $0) } ?? url.deletingLastPathComponent()
        let main: RelPath
        if isDir {
            guard let picked = pickMain(in: url) else { return false }
            main = picked
        } else if let project = OpenProjects.shared.projects.first(where: { path.hasPrefix($0.rootURL.standardizedFileURL.path + "/") }),
                  let file = RelPath(String(path.dropFirst(project.rootURL.standardizedFileURL.path.count + 1))) {
            project.select(file)
            openWindow(value: project.id)
            return true
        } else if FileKind.isTypst(path), let file = RelPath(String(path.dropFirst(root.standardizedFileURL.path.count + 1))) {
            main = file
        } else {
            return open(root)
        }
        do { openWindow(value: try recents.register(root: root, main: main)) } catch {
            showAlert("Could Not Open \"\(root.lastPathComponent)\"", error)
            return false
        }
        return true
    }

    /// The document a folder opens with: the last one, else the only one, else the one the user picks. Nil if there is none
    /// (the user is told) or on Cancel.
    private func pickMain(in root: URL) -> RelPath? {
        if let known = recents.records.first(where: { $0.rootPath == root.standardizedFileURL.path })?.main,
           FileManager.default.fileExists(atPath: root.appending(path: known.raw).path) { return known }
        let found = MainFile.candidates(in: root)
        guard found.count > 1 else {
            if found.isEmpty { showAlert("No Typst File", "\"\(root.lastPathComponent)\" contains no .typ file.") }
            return found.first
        }
        let menu = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 300, height: 25))
        menu.addItems(withTitles: found.map(\.raw))
        menu.setAccessibilityLabel(String(localized: "Main document"))
        let a = NSAlert()
        a.messageText = String(localized: "Which document do you want to preview?")
        a.informativeText = String(localized: "\"\(root.lastPathComponent)\" has several documents. You can switch between them in the toolbar at any time.")
        a.accessoryView = menu
        a.addButton(withTitle: String(localized: "Open"))
        a.addButton(withTitle: String(localized: "Cancel"))
        return a.runModal() == .alertFirstButtonReturn ? found[menu.indexOfSelectedItem] : nil
    }
}
