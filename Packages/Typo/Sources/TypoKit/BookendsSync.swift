import CryptoKit
import Foundation
import TypstEngine

/// A project's link to a Bookends library: which library and group, and which file it fills: BibTeX for `.bib`,
/// hayagriva for `.yml`. Kept in UserDefaults per project, never in the project folder.
public struct BookendsLink: Codable, Equatable, Sendable {
    /// The library's window name, e.g. "Library1.bdb".
    public var library: String
    /// Nil: the whole library.
    public var group: BookendsGroup?
    public var target: RelPath
    public var lastSynced: Date?
    public var entryCount: Int?
    /// The library's state at the last sync (BookendsClient.stamp), prefixed by the writer's version.
    var stamp: String?
    /// SHA-256 of the text the last sync wrote: `stamp` is trusted only while the file still has that text.
    var digest: String?

    public init(library: String, group: BookendsGroup?, target: RelPath) {
        self.library = library; self.group = group; self.target = target
    }

    public var format: BookendsFormat { BookendsFormat(path: target.raw) ?? .bibtex }
    public var libraryName: String { group?.name ?? (library as NSString).deletingPathExtension }

    /// Raise it when BookendsExport writes something else for the same library, so linked files are rewritten.
    static let writerVersion = 1

    static func digest(_ text: String) -> String { SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined() }

    func sameSource(as other: BookendsLink) -> Bool { library == other.library && group == other.group && target == other.target }
}

struct BookendsLinkStore {
    nonisolated(unsafe) private let defaults: UserDefaults
    private let key: String

    init(_ id: ProjectID, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        key = "Typo.bookends.\(id.raw)"
    }

    func load() -> BookendsLink? { defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(BookendsLink.self, from: $0) } }

    func save(_ link: BookendsLink?) {
        if let link { defaults.set(try? JSONEncoder().encode(link), forKey: key) } else { defaults.removeObject(forKey: key) }
    }
}

extension Buffer {
    /// The file Bookends fills.
    public var isBookendsManaged: Bool { project.bookendsLink?.target == path }
    /// A reference manager fills the file: the editors show it read-only, since every sync overwrites it.
    public var isSynced: Bool { isZoteroManaged || isBookendsManaged }
}

extension Project {
    /// Links the project to `link` (replacing any link); the caller syncs next. Unsaved text of the target is saved
    /// first, so the sync can take over the file. A Zotero link to the same file ends: only one of them can fill it.
    public func connectBookends(_ link: BookendsLink) async {
        try? await saveAll()
        if zoteroLink?.target == link.target { disconnectZotero() }
        bookendsError = nil
        bookendsLink = link
    }

    /// Drops the link; the file stays as an ordinary, editable bibliography.
    public func disconnectBookends() {
        bookendsLink = nil
        bookendsError = nil
    }

    /// Reads the linked library if it changed since the last sync and rewrites the target file if its text changed.
    /// Only the target file is touched. Does nothing while another sync runs; failures land in `bookendsError`.
    public func syncBookends(transport: @escaping BookendsTransport = BookendsScript.osascript, now: Date = .now) async {
        guard let link = bookendsLink, !bookendsSyncing else { return }
        bookendsSyncing = true
        defer { bookendsSyncing = false }
        let client = BookendsClient(transport: transport)
        do {
            let stamp = try await "\(BookendsLink.writerVersion) " + client.stamp(library: link.library, group: link.group)
            // A missing or changed file must be rewritten even when the library did not change.
            let current = exists(link.target) ? buffers[link.target]?.storage.string ?? (try? String(contentsOf: url(for: link.target), encoding: .utf8)) : nil
            let intact = current.map(BookendsLink.digest) == link.digest && link.digest != nil
            var file: (text: String, count: Int)?
            if !intact || stamp != link.stamp {
                let items = try await client.items(library: link.library, group: link.group)
                let format = link.format
                file = await Task.detached { BookendsExport.file(items, format: format) }.value
            }
            guard var next = bookendsLink, next.sameSource(as: link) else { return }     // disconnected or relinked meanwhile
            if let file {
                try await writeSynced(file.text, to: link.target, actionName: String(localized: "Sync from Bookends", bundle: .module),
                                      unsaved: BookendsError.unsavedChanges(link.target.name))
                next.stamp = stamp
                next.digest = BookendsLink.digest(file.text)
                next.entryCount = file.count
            }
            next.lastSynced = now
            bookendsLink = next
            bookendsError = nil
        } catch {
            guard bookendsLink?.sameSource(as: link) == true else { return }
            bookendsError = error.localizedDescription
        }
    }
}
