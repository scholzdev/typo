import SwiftUI
import TypoKit
import TypstEngine

/// Above the bibliography file that Zotero or Bookends fills, in the form and the source view alike; the editors show it read-only.
struct ReferenceManagerBanner: View {
    let title: LocalizedStringKey
    let libraryName: String
    let lastSynced: Date?
    let entryCount: Int?
    let error: String?
    let syncing: Bool
    /// What VoiceOver calls the spinner.
    let syncingLabel: LocalizedStringKey
    let disconnectHelp: LocalizedStringKey
    let sync: () async -> Void
    let disconnect: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Label(title, systemImage: "books.vertical.fill").fontWeight(.medium)
                // Redrawn on a timer: "Last synced 6 seconds ago" would otherwise stay until something else changes.
                TimelineView(.periodic(from: .now, by: 10)) { _ in Text(details).foregroundStyle(.secondary).lineLimit(1) }
                Spacer()
                if syncing { ProgressView().controlSize(.small).accessibilityLabel(syncingLabel) }
                Button("Sync Now") { Task { await sync() } }.buttonStyle(.glass).disabled(syncing)
                Button("Disconnect", action: disconnect).buttonStyle(.glass).help(disconnectHelp)
            }
            if let error {
                Text(error).font(.callout).foregroundStyle(.red).textSelection(.enabled)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .glassEffect(.regular, in: .rect(cornerRadius: 14))
        .padding(.horizontal, 8).padding(.top, 8)
    }

    private var details: String {
        let synced = lastSynced.map { String(localized: "Last synced \($0.formatted(.relative(presentation: .named)))") } ?? String(localized: "Not synced yet")
        return ([libraryName, synced] + [entryCount.map { String(localized: "\($0) entries") }].compactMap { $0 }).joined(separator: " \u{00B7} ")
    }
}

/// The sheet that connects Zotero or Bookends: the sections that differ, the last error, then the buttons.
struct ReferenceManagerSheet<Sections: View>: View {
    let error: String?
    let busy: Bool
    /// What VoiceOver calls the spinner.
    let busyLabel: LocalizedStringKey
    /// Everything needed to connect is filled in.
    let ready: Bool
    let connect: () async -> Void
    @ViewBuilder let sections: Sections
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Form {
                sections
                if let error {
                    Text(error).foregroundStyle(.red).font(.callout).textSelection(.enabled)
                }
            }
            .formStyle(.grouped)
            HStack {
                if busy { ProgressView().controlSize(.small).accessibilityLabel(busyLabel) }
                Spacer()
                SheetButtons(ok: "Connect", disabled: busy || !ready, cancel: { dismiss() }, action: { Task { await connect() } })
            }
            .padding(14)
        }
        .frame(width: 500)
    }
}

/// The file to fill: typed, or picked from the project's files of that kind.
struct TargetFileRows: View {
    let label: LocalizedStringKey
    let prompt: String
    let existing: [RelPath]
    /// `target` as a path, nil while it isn't a valid one.
    let path: RelPath?
    @Binding var target: String

    var body: some View {
        TextField(label, text: $target, prompt: Text(verbatim: prompt))
        if !existing.isEmpty {
            Picker("Existing File", selection: Binding(get: { path.flatMap { existing.contains($0) ? $0 : nil } }, set: { if let p = $0 { target = p.raw } })) {
                Text("New File").tag(RelPath?.none)
                ForEach(existing, id: \.self) { Text($0.raw).tag(Optional($0)) }
            }
        }
    }
}
