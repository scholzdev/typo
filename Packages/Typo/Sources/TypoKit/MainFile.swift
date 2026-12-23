import Foundation
import TypstEngine

/// Finds the documents a folder can be opened with.
public enum MainFile {
    /// The .typ file directly in `root` (main.typ, else the first by name). Without one, the same for the topmost folder
    /// of every branch below it: a project may keep each document in a folder of its own.
    /// shortcut: looks into at most 2000 folders, so that opening a home folder does not hang; raise it for larger projects.
    public static func candidates(in root: URL) -> [RelPath] {
        var found: [RelPath] = [], level = [""], visited = 0
        while !level.isEmpty {
            var next: [String] = []
            for prefix in level {
                guard visited < 2000 else { break }
                visited += 1
                let entries = (try? FileManager.default.contentsOfDirectory(at: root.appending(path: prefix), includingPropertiesForKeys: [.isDirectoryKey, .isPackageKey],
                                                                            options: .skipsHiddenFiles)) ?? []
                var files: [String] = [], folders: [String] = []
                for e in entries {
                    let v = try? e.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
                    if v?.isDirectory != true { files.append(e.lastPathComponent) }
                    else if v?.isPackage != true { folders.append(e.lastPathComponent) }
                }
                let typs = files.filter(FileKind.isTypst).sorted()
                if let name = typs.contains("main.typ") ? "main.typ" : typs.first {
                    if let path = RelPath(prefix + name) { found.append(path) }
                } else {
                    next += folders.map { prefix + $0 + "/" }
                }
            }
            level = next
        }
        return found.sorted { $0.raw.localizedStandardCompare($1.raw) == .orderedAscending }
    }
}
