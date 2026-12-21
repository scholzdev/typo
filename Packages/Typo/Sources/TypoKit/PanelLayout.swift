import CoreGraphics

/// The side panels of a project window around the editor.
public enum Panel: Sendable, Hashable, CaseIterable {
    case navigator, preview, inspector
}

/// Which panels fit beside an editor that never gets narrower than its minimum. A panel that does not fit collapses,
/// the inspector first, then the navigator, then the preview, unless it is the one the user opened last.
public enum PanelLayout {
    public static let editorMinimum: CGFloat = 500
    /// Each editor pane of the split editor keeps this much.
    public static let splitPaneMinimum: CGFloat = 320

    public static func width(of panel: Panel) -> CGFloat {
        switch panel {
        case .navigator: 300
        case .preview: 320
        case .inspector: 280
        }
    }

    /// The order panels keep their place in: the last one goes first.
    static let keepOrder: [Panel] = [.preview, .navigator, .inspector]

    public static func editorWidth(split: Bool) -> CGFloat { split ? 2 * splitPaneMinimum : editorMinimum }

    public static func requiredWidth(_ wanted: Set<Panel>, editor: CGFloat = editorMinimum) -> CGFloat {
        wanted.reduce(editor) { $0 + width(of: $1) }
    }

    /// The wanted panels reduced to those that fit in `windowWidth`. `priority`, the panel opened last, is placed first.
    /// Once a wanted panel does not fit, none after it shows either: a narrow inspector must not stay when the
    /// navigator before it went.
    public static func visible(windowWidth: CGFloat, wanted: Set<Panel>, priority: Panel? = nil, editor: CGFloat = editorMinimum) -> Set<Panel> {
        var order = keepOrder
        if let p = priority, let i = order.firstIndex(of: p) { order.insert(order.remove(at: i), at: 0) }
        var room = windowWidth - editor, shown: Set<Panel> = []
        for p in order where wanted.contains(p) {
            guard width(of: p) <= room else { break }
            room -= width(of: p)
            shown.insert(p)
        }
        return shown
    }
}
