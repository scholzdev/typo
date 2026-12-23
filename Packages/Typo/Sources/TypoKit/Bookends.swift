import Foundation

/// Reading the library open in the Bookends app through its scripting interface. Read-only: the script only gets
/// properties. It never calls Bookends' `format` command, which doesn't return in useful time for a large library and
/// leaves out DOIs; Typo writes the bibliography itself (BookendsExport.swift).

/// Runs a request in Bookends and returns its JSON answer. Tests inject stubs; the app uses `BookendsScript.osascript`.
public typealias BookendsTransport = @Sendable (BookendsRequest) async throws -> Data

public struct BookendsRequest: Codable, Equatable, Sendable {
    public enum Command: String, Codable, Sendable { case libraries, stamp, items }
    public var command: Command
    public var library: String?
    /// A group's ID; nil for the whole library.
    public var group: String?
}

public struct BookendsGroup: Identifiable, Hashable, Sendable, Codable {
    public let id: String
    /// "Folder › Group" for a group inside a folder.
    public let name: String
    public init(id: String, name: String) { self.id = id; self.name = name }
}

public struct BookendsLibrary: Identifiable, Hashable, Sendable {
    /// The window's name, e.g. "Library1.bdb".
    public let name: String
    public let groups: [BookendsGroup]
    public var id: String { name }
    public init(name: String, groups: [BookendsGroup]) { self.name = name; self.groups = groups }
}

/// One reference, its fields as Bookends stores them.
public struct BookendsItem: Equatable, Sendable {
    public var id = "", type = 9
    public var citekey = "", title = "", authors = "", editors = "", journal = "", volume = "", pages = "", date = ""
    public var publisher = "", location = "", url = "", doi = "", isbn = ""
    /// The edition of a book, the degree of a dissertation.
    public var user2 = ""
}

public enum BookendsError: Error, Equatable, LocalizedError {
    case notInstalled, notRunning, notAllowed, timedOut, changedWhileReading
    case libraryClosed(String)
    case groupMissing(String)
    case unsavedChanges(String)
    case script(String)

    public var errorDescription: String? {
        switch self {
        case .notInstalled: String(localized: "Bookends isn\u{2019}t installed on this Mac.", bundle: .module)
        case .notRunning: String(localized: "Bookends isn\u{2019}t running.", bundle: .module)
        case .notAllowed: String(localized: "Allow Typo to control Bookends in System Settings \u{203A} Privacy & Security \u{203A} Automation.", bundle: .module)
        case .timedOut: String(localized: "Bookends didn\u{2019}t answer. It may be busy or showing a dialog.", bundle: .module)
        case .changedWhileReading: String(localized: "The Bookends library changed while Typo was reading it. Sync again.", bundle: .module)
        case .libraryClosed(let n): String(localized: "The library \u{201C}\(n)\u{201D} isn\u{2019}t open in Bookends.", bundle: .module)
        case .groupMissing(let n): String(localized: "The group \u{201C}\(n)\u{201D} is no longer in the Bookends library.", bundle: .module)
        case .unsavedChanges(let f): String(localized: "\u{201C}\(f)\u{201D} has unsaved changes, so Bookends didn\u{2019}t overwrite it. Save or revert it, then sync again.", bundle: .module)
        case .script(let m): m
        }
    }
}

public struct BookendsClient: Sendable {
    let transport: BookendsTransport

    public init(transport: @escaping BookendsTransport = BookendsScript.osascript) { self.transport = transport }

    /// The libraries open in Bookends, each with its groups sorted by their "Folder › Group" names.
    public func libraries() async throws -> [BookendsLibrary] {
        struct Raw: Decodable {
            struct Group: Decodable { let id: String; let name: String; let children: [String] }
            let name: String
            let groups: [Group]
        }
        return try await answer(BookendsRequest(command: .libraries), as: [Raw].self).map { library in
            let names = Dictionary(library.groups.map { ($0.id, $0.name) }, uniquingKeysWith: { a, _ in a })
            let parents = Dictionary(library.groups.flatMap { g in g.children.map { ($0, g.id) } }, uniquingKeysWith: { a, _ in a })
            func path(_ id: String, depth: Int = 0) -> String {
                let name = names[id] ?? id
                guard let p = parents[id], depth < 32 else { return name }
                return path(p, depth: depth + 1) + " \u{203A} " + name
            }
            return BookendsLibrary(name: library.name, groups: library.groups.map { BookendsGroup(id: $0.id, name: path($0.id)) }
                .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending })
        }
    }

    /// Changes whenever a reference is added, removed, trashed or edited. Much cheaper than `items`.
    public func stamp(library: String, group: BookendsGroup?) async throws -> String {
        struct Raw: Decodable { let id: [String]; let modified: [Double?]; let intrash: [Bool?] }
        let r = try await answer(BookendsRequest(command: .stamp, library: library, group: group?.id), as: Raw.self, group: group)
        guard r.modified.count == r.id.count, r.intrash.count == r.id.count else { throw BookendsError.changedWhileReading }
        let rows = r.id.indices.map { "\(r.id[$0]) \(r.modified[$0] ?? 0) \(r.intrash[$0] ?? false)" }
        return BookendsLink.digest(Set(rows).sorted().joined(separator: "\n"))
    }

    /// The references of the library or of `group`, without those in the trash, oldest first.
    public func items(library: String, group: BookendsGroup?) async throws -> [BookendsItem] {
        struct Raw: Decodable { let id: [String]; let idAfter: [String]; let type: [Int?]; let intrash: [Bool?]; let text: [String: [String?]] }
        let r = try await answer(BookendsRequest(command: .items, library: library, group: group?.id), as: Raw.self, group: group)
        // Bookends answers field by field: a library that changed in between would mix up the references.
        let n = r.id.count
        guard r.id == r.idAfter, r.type.count == n, r.intrash.count == n, r.text.values.allSatisfy({ $0.count == n }) else { throw BookendsError.changedWhileReading }
        let fields: [(String, WritableKeyPath<BookendsItem, String>)] = [
            ("citekey", \.citekey), ("title", \.title), ("authors", \.authors), ("editors", \.editors), ("journal", \.journal),
            ("volume", \.volume), ("pages", \.pages), ("publicationDateString", \.date), ("publisher", \.publisher),
            ("location", \.location), ("url", \.url), ("doi", \.doi), ("isbn", \.isbn), ("user2", \.user2),
        ]
        var seen: Set<String> = []       // a reference can be in several groups of a folder
        var out: [BookendsItem] = []
        for i in 0..<n where r.intrash[i] != true && seen.insert(r.id[i]).inserted {
            var item = BookendsItem(id: r.id[i], type: r.type[i] ?? 9)
            for (name, path) in fields { item[keyPath: path] = r.text[name]?[i] ?? "" }
            out.append(item)
        }
        return out.sorted { $0.id.localizedStandardCompare($1.id) == .orderedAscending }
    }

    private struct Failure: Decodable { let error: String }

    private func answer<T: Decodable>(_ request: BookendsRequest, as: T.Type, group: BookendsGroup? = nil) async throws -> T {
        let data = try await transport(request)
        if let f = try? JSONDecoder().decode(Failure.self, from: data) {
            switch f.error {
            case "notRunning": throw BookendsError.notRunning
            case "libraryClosed": throw BookendsError.libraryClosed(request.library ?? "")
            case "groupMissing": throw BookendsError.groupMissing(group?.name ?? request.group ?? "")
            default: throw BookendsError.script(f.error)
            }
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}

public enum BookendsScript {
    /// The request comes as a JSON argument, so no name ever becomes part of the code. One property per event: each
    /// takes Bookends about half a second for 2,000 references, so it stays usable during a sync.
    static let source = """
    function run(argv) {
      const q = JSON.parse(argv[0]), app = Application('com.sonnysoftware.bookends2')
      const fail = e => JSON.stringify({error: e})
      if (!app.running()) return fail('notRunning')
      const names = app.libraryWindows.name(), ids = app.libraryWindows.id()
      if (q.command === 'libraries') {
        return JSON.stringify(names.map((name, i) => {
          const all = app.libraryWindows.byId(ids[i]).groupItems
          const gid = all.id(), gname = all.name(), folder = all.folder()
          return {name, groups: gid.map((id, j) => ({id, name: gname[j], children: folder[j] ? all.byId(id).groupItems.id() : []}))}
        }))
      }
      const at = names.indexOf(q.library)
      if (at < 0) return fail('libraryClosed')
      const w = app.libraryWindows.byId(ids[at])
      let sources = [w]
      if (q.group != null) {
        if (!w.groupItems.id().includes(q.group)) return fail('groupMissing')
        // A folder claims every reference of the library as its own, so read the groups inside it.
        const seen = new Set()
        const leaves = id => {
          if (seen.has(id)) return []
          seen.add(id)
          const g = w.groupItems.byId(id)
          return g.folder() ? g.groupItems.id().flatMap(leaves) : [g]
        }
        sources = leaves(q.group)
      }
      sources = sources.filter(s => s.publicationItems.length > 0)
      const read = p => sources.flatMap(s => s.publicationItems[p]())
      const id = read('id')
      if (q.command === 'stamp') {
        return JSON.stringify({id, modified: read('dateModified').map(d => d ? d.getTime() : null), intrash: read('intrash')})
      }
      const text = {}
      for (const p of ['citekey', 'title', 'authors', 'editors', 'journal', 'volume', 'pages', 'publicationDateString',
                       'publisher', 'location', 'url', 'doi', 'isbn', 'user2']) text[p] = read(p)
      return JSON.stringify({id, type: read('type'), intrash: read('intrash'), text, idAfter: read('id')})
    }
    """

    /// A separate process rather than NSAppleScript, which would block the main thread while Bookends works.
    public static let osascript: BookendsTransport = { request in
        let argument = String(decoding: try JSONEncoder().encode(request), as: UTF8.self)
        let (status, out, err, timedOut) = try await run(["-l", "JavaScript", "-e", source, argument], timeout: 120)
        if timedOut { throw BookendsError.timedOut }
        guard status == 0 else { throw error(from: err) }
        return out
    }

    static func error(from stderr: String) -> BookendsError {
        if stderr.contains("-1743") { return .notAllowed }
        if stderr.contains("-1712") { return .timedOut }
        if stderr.contains("-600)") || stderr.contains("-609)") { return .notRunning }      // quit meanwhile
        if stderr.contains("Application can't be found") { return .notInstalled }
        return .script(stderr.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private final class Box: @unchecked Sendable { var err = Data(); var fired = false }

    private static func run(_ args: [String], timeout: TimeInterval) async throws -> (Int32, Data, String, Bool) {
        try await withCheckedThrowingContinuation { c in
            DispatchQueue.global().async {
                let p = Process(), o = Pipe(), e = Pipe(), box = Box()
                p.executableURL = URL(filePath: "/usr/bin/osascript")
                p.arguments = args
                p.standardInput = FileHandle.nullDevice; p.standardOutput = o; p.standardError = e
                do { try p.run() } catch { c.resume(throwing: error); return }
                let killer = DispatchWorkItem { box.fired = true; p.terminate() }
                DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: killer)
                let drained = DispatchGroup()
                drained.enter()
                DispatchQueue.global().async { box.err = e.fileHandleForReading.readDataToEndOfFile(); drained.leave() }
                let out = o.fileHandleForReading.readDataToEndOfFile()
                drained.wait()
                p.waitUntilExit()
                killer.cancel()
                c.resume(returning: (p.terminationStatus, out, String(decoding: box.err, as: UTF8.self), box.fired))
            }
        }
    }
}
