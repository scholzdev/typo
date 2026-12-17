import SwiftUI
import TypoKit
import TypstEngine

extension Project {
    /// While the window is open: a sync now (the project just opened or was linked), then every five minutes.
    /// Cheap when nothing changed: only the references' modification dates are read.
    func runBookendsSync() async {
        while bookendsLink != nil, !Task.isCancelled {
            await syncBookends()
            try? await Task.sleep(for: .seconds(300))
        }
    }
}

/// Above the bibliography file that Bookends fills, in the form and the source view alike; the editors show it read-only.
struct BookendsBanner: View {
    let project: Project
    let buffer: Buffer

    var body: some View {
        if buffer.isBookendsManaged, let link = project.bookendsLink {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Label("Managed by Bookends", systemImage: "books.vertical.fill").fontWeight(.medium)
                    Text(details(link)).foregroundStyle(.secondary).lineLimit(1)
                    Spacer()
                    if project.bookendsSyncing { ProgressView().controlSize(.small).accessibilityLabel("Reading from Bookends") }
                    Button("Sync Now") { Task { await syncNow() } }.buttonStyle(.glass).disabled(project.bookendsSyncing)
                    Button("Disconnect") { project.disconnectBookends() }.buttonStyle(.glass)
                        .help("Stop syncing; the file stays as an ordinary bibliography")
                }
                if let error = project.bookendsError {
                    Text(error).font(.callout).foregroundStyle(.red).textSelection(.enabled)
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .glassEffect(.regular, in: .rect(cornerRadius: 14))
            .padding(.horizontal, 8).padding(.top, 8)
        }
    }

    /// VoiceOver hears how a sync the user started ended; the ones in the background stay silent.
    private func syncNow() async {
        await project.syncBookends()
        guard project.bookendsLink != nil else { return }       // disconnected meanwhile
        announce(project.bookendsError ?? String(localized: "Synced with Bookends"))
    }

    private func details(_ link: BookendsLink) -> String {
        let synced = link.lastSynced.map { String(localized: "Last synced \($0.formatted(.relative(presentation: .named)))") } ?? String(localized: "Not synced yet")
        return ([link.libraryName, synced] + [link.entryCount.map { String(localized: "\($0) entries") }].compactMap { $0 }).joined(separator: " \u{00B7} ")
    }
}

/// Speaks `message` in VoiceOver: text that appears away from its cursor goes unnoticed.
private func announce(_ message: String) { AccessibilityNotification.Announcement(message).post() }

/// Connect Bookends: the open library, the group, the format and the file it fills.
struct BookendsConnectSheet: View {
    let project: Project
    /// The file to suggest as the target, e.g. the one the BibTeX editor shows.
    var suggested: RelPath?
    @Environment(\.dismiss) private var dismiss
    @State private var libraries: [BookendsLibrary] = []
    @State private var library = ""
    @State private var group: BookendsGroup?
    @State private var format = BookendsFormat.bibtex
    @State private var target = ""
    @State private var error: String?
    @State private var busy = false

    private var existing: [RelPath] { project.allFiles.filter { BookendsFormat(path: $0.raw) == format } }
    private var targetPath: RelPath? {
        let t = target.trimmingCharacters(in: .whitespaces)
        return BookendsFormat(path: t) == format ? RelPath(t) : nil
    }
    private var groups: [BookendsGroup] { libraries.first { $0.name == library }?.groups ?? [] }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    HStack {
                        Picker("Library", selection: $library) {
                            ForEach(libraries) { Text(($0.name as NSString).deletingPathExtension).tag($0.name) }
                        }
                        Button("Reload") { Task { await load() } }.disabled(busy)
                    }
                    Picker("Group", selection: $group) {
                        Text("All References").tag(BookendsGroup?.none)
                        ForEach(groups) { Text($0.name).tag(Optional($0)) }
                    }
                } footer: {
                    Text("Reads the libraries open in the Bookends app on this Mac. Typo only reads, never changes them.")
                }
                Section {
                    Picker("Format", selection: $format) {
                        Text(verbatim: "BibTeX").tag(BookendsFormat.bibtex)
                        Text(verbatim: "Hayagriva").tag(BookendsFormat.hayagriva)
                    }
                    .pickerStyle(.segmented)
                    TextField("Bibliography File", text: $target, prompt: Text(verbatim: "refs." + format.fileExtension))
                    if !existing.isEmpty {
                        Picker("Existing File", selection: Binding(get: { targetPath.flatMap { existing.contains($0) ? $0 : nil } }, set: { if let p = $0 { target = p.raw } })) {
                            Text("New File").tag(RelPath?.none)
                            ForEach(existing, id: \.self) { Text($0.raw).tag(Optional($0)) }
                        }
                    }
                } footer: {
                    Text("Hayagriva is Typst\u{2019}s own YAML format. Every sync overwrites this file with the library\u{2019}s entries. No other file is changed.")
                }
                if let error {
                    Text(error).foregroundStyle(.red).font(.callout).textSelection(.enabled)
                }
            }
            .formStyle(.grouped)
            HStack {
                if busy { ProgressView().controlSize(.small).accessibilityLabel("Reading from Bookends") }
                Spacer()
                SheetButtons(ok: "Connect", disabled: busy || library.isEmpty || targetPath == nil, cancel: { dismiss() }, action: { Task { await connect() } })
            }
            .padding(14)
        }
        .frame(width: 500)
        .onAppear {
            let file = project.bookendsLink?.target ?? suggested
            format = file.flatMap { BookendsFormat(path: $0.raw) } ?? .bibtex
            target = (file ?? existing.first)?.raw ?? "refs.bib"
        }
        .task { await load() }
        .onChange(of: library) { if let g = group, !groups.contains(g) { group = nil } }
        .onChange(of: format) {
            let t = target.trimmingCharacters(in: .whitespaces)
            if BookendsFormat(path: t) != format { target = ((t.isEmpty ? "refs" : t) as NSString).deletingPathExtension + "." + format.fileExtension }
        }
    }

    private func load() async {
        busy = true
        defer { busy = false }
        do {
            libraries = try await BookendsClient().libraries()
            error = libraries.isEmpty ? String(localized: "Open a library in Bookends, then choose Reload.") : nil
            let link = project.bookendsLink
            if !libraries.contains(where: { $0.name == library }) {
                library = (libraries.first { $0.name == link?.library } ?? libraries.first)?.name ?? ""
                group = link?.library == library ? groups.first { $0.id == link?.group?.id } : nil
            }
        } catch let e { error = e.localizedDescription }
        if let error { announce(error) }
    }

    private func connect() async {
        guard let targetPath else { return }
        if project.allFiles.contains(targetPath), project.bookendsLink?.target != targetPath,
           !confirm("Replace \u{201C}\(targetPath.name)\u{201D} with your Bookends library?", "Its current entries are overwritten by every sync. To get them back, disconnect Bookends, then use Edit \u{203A} Undo.", ok: "Replace") {
            return
        }
        busy = true
        defer { busy = false }
        await project.connectBookends(BookendsLink(library: library, group: group, target: targetPath))
        await project.syncBookends()
        if let e = project.bookendsError { error = e; announce(e) } else { dismiss() }
    }
}
