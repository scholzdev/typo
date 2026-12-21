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
    static let writerVersion = 2

    static func digest(_ text: String) -> String { SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined() }

    func sameSource(as other: BookendsLink) -> Bool { library == other.library && group == other.group && target == other.target }
}

struct BookendsLinkStore {
    nonisolated(unsafe) private let defaults: UserDefaults
    private let key: String
    private let keysKey: String

    init(_ id: ProjectID, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        key = "Typo.bookends.\(id.raw)"
        keysKey = "Typo.bookendsKeys.\(id.raw)"
    }

    func load() -> BookendsLink? { defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(BookendsLink.self, from: $0) } }

    func save(_ link: BookendsLink?) {
        if let link { defaults.set(try? JSONEncoder().encode(link), forKey: key) } else { defaults.removeObject(forKey: key) }
    }

    /// The citation keys of the last sync, by library. Apart from the link: they outlive it, so connecting again (with
    /// another group or file, or after a disconnect) keeps what the documents cite.
    func keys(library: String) -> BookendsKeys { allKeys()[library] ?? [:] }

    func save(_ keys: BookendsKeys, library: String) {
        var all = allKeys()
        guard all[library] != keys else { return }
        all[library] = keys
        defaults.set(try? JSONEncoder().encode(all), forKey: keysKey)
    }

    private func allKeys() -> [String: BookendsKeys] { defaults.data(forKey: keysKey).flatMap { try? JSONDecoder().decode([String: BookendsKeys].self, from: $0) } ?? [:] }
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
    /// Only the target file is touched. Waits for a running sync first: it may have read another link or older
    /// references. Failures land in `bookendsError`.
    public func syncBookends(transport: @escaping BookendsTransport = BookendsScript.osascript, now: Date = .now) async {
        while let running = bookendsSync { await running.value }
        guard !Task.isCancelled, let link = bookendsLink else { return }
        let sync = Task {
            defer { bookendsSync = nil }       // here, not after the await below: a waiting call may resume first
            await runSync(link, transport: transport, now: now)
        }
        bookendsSync = sync
        await sync.value
    }

    private func runSync(_ link: BookendsLink, transport: @escaping BookendsTransport, now: Date) async {
        let client = BookendsClient(transport: transport)
        do {
            let stamp = try await "\(BookendsLink.writerVersion) " + client.stamp(library: link.library, group: link.group)
            // A missing or changed file must be rewritten even when the library did not change.
            let current = exists(link.target) ? buffers[link.target]?.storage.string ?? (try? String(contentsOf: url(for: link.target), encoding: .utf8)) : nil
            let intact = current.map(BookendsLink.digest) == link.digest && link.digest != nil
            var file: (text: String, count: Int, keys: BookendsKeys)?
            if !intact || stamp != link.stamp {
                let items = try await client.items(library: link.library, group: link.group)
                let format = link.format, known = BookendsLinkStore(id, defaults: defaults).keys(library: link.library)
                file = await Task.detached { BookendsExport.file(items, format: format, known: known) }.value
            }
            guard var next = bookendsLink, next.sameSource(as: link) else { return }     // disconnected or relinked meanwhile
            if let file {
                try await writeSynced(file.text, to: link.target, actionName: String(localized: "Sync from Bookends", bundle: .module),
                                      unsaved: BookendsError.unsavedChanges(link.target.name))
                BookendsLinkStore(id, defaults: defaults).save(file.keys, library: link.library)
                guard let latest = bookendsLink, latest.sameSource(as: link) else { return }     // or while writing
                next = latest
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
