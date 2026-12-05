import AppKit
import SwiftUI

/// Editor and preview side by side in a real `NSSplitView`. SwiftUI's `HSplitView` re-derives the divider
/// from the children's ideal sizes whenever they change, so the split jumped with content. Here the panes
/// carry no intrinsic size, the divider is autosaved under `autosaveName`, and hiding the trailing pane
/// (pop-out) remembers the divider and puts it back.
struct SplitPanes<Leading: View, Trailing: View>: NSViewRepresentable {
    let autosaveName: String
    let showsTrailing: Bool
    /// The narrowest each pane gets, also while the window resizes; the leading pane wins when both do not fit.
    var leadingMin: CGFloat = 320
    var trailingMin: CGFloat = 280
    let leading: Leading
    let trailing: Trailing

    /// Keeps the split below the window's toolbar and title area (`contentLayoutRect`). A full-size content
    /// window lets the detail column reach under it, and the editor's gutter line then ran through the title.
    final class Container: NSView {
        let split = Split()
        private var observation: NSKeyValueObservation?

        override init(frame: NSRect) {
            super.init(frame: frame)
            addSubview(split)
        }
        required init?(coder: NSCoder) { fatalError("not used") }

        override func viewDidMoveToWindow() {
            observation = window?.observe(\.contentLayoutRect) { [weak self] _, _ in
                MainActor.assumeIsolated { self?.needsLayout = true }
            }
            needsLayout = true
        }

        override func layout() {
            super.layout()
            var frame = bounds
            if let window { frame = frame.intersection(convert(window.contentLayoutRect, from: nil)) }
            if split.frame != frame { split.frame = frame }
        }
    }

    final class Split: NSSplitView {
        var needsHalf = false
        var wantsTrailing = true
        var leadingMin: CGFloat = 320
        var trailingMin: CGFloat = 280

        /// The divider position that keeps both panes at their minimum, the leading one first.
        func clamped(_ position: CGFloat) -> CGFloat {
            let room = bounds.width - dividerThickness
            return min(max(position, min(leadingMin, room)), max(room - trailingMin, min(leadingMin, room)))
        }
        // NSSplitView keeps drawing the divider of a hidden pane at its old position: a stray line through the editor.
        override func drawDivider(in rect: NSRect) {
            if subviews.count == 2, subviews[1].isHidden { return }
            super.drawDivider(in: rect)
        }
        override func layout() {
            // The autosave restore can un-hide a trailing pane that was open when the divider was saved.
            if subviews.count == 2, subviews[1].isHidden == wantsTrailing { subviews[1].isHidden = !wantsTrailing }
            super.layout()
            // A hidden trailing pane (pop-out, split editor off) gives its width back; NSSplitView leaves a gap.
            if subviews.count == 2, subviews[1].isHidden, subviews[0].frame != bounds { subviews[0].frame = bounds; needsDisplay = true }
            if needsHalf, bounds.width > 0 {
                needsHalf = false
                setPosition(clamped((bounds.width - dividerThickness) / 2), ofDividerAt: 0)
            } else if subviews.count == 2, !subviews[1].isHidden, bounds.width > 0 {
                // NSSplitView shares a window resize proportionally and ignores the minimums.
                let position = subviews[0].frame.width, wanted = clamped(position)
                if abs(wanted - position) > 0.5 { setPosition(wanted, ofDividerAt: 0) }
            }
        }
    }

    final class Coordinator: NSObject, NSSplitViewDelegate {
        var leading: NSHostingView<Leading>!
        var trailing: NSHostingView<Trailing>!
        var savedPosition: CGFloat?

        func splitView(_ s: NSSplitView, canCollapseSubview v: NSView) -> Bool { false }
        func splitView(_ s: NSSplitView, constrainSplitPosition p: CGFloat, ofSubviewAt i: Int) -> CGFloat {
            (s as? Split)?.clamped(p) ?? p
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> Container {
        let c = context.coordinator
        c.leading = NSHostingView(rootView: leading)
        c.trailing = NSHostingView(rootView: trailing)
        c.leading.sizingOptions = []     // sizes come from the split view only
        c.trailing.sizingOptions = []
        let container = Container()
        let split = container.split
        split.isVertical = true
        split.dividerStyle = .thin
        split.delegate = c
        split.addSubview(c.leading)
        split.addSubview(c.trailing)
        // No stored divider yet: start at half. A stored one is applied by setting the autosave name.
        split.needsHalf = UserDefaults.standard.object(forKey: "NSSplitView Subview Frames \(autosaveName)") == nil
        split.autosaveName = autosaveName
        c.trailing.isHidden = !showsTrailing
        split.wantsTrailing = showsTrailing
        split.leadingMin = leadingMin
        split.trailingMin = trailingMin
        return container
    }

    func updateNSView(_ container: Container, context: Context) {
        let c = context.coordinator
        let split = container.split
        c.leading.rootView = leading
        c.trailing.rootView = trailing
        split.wantsTrailing = showsTrailing
        if split.leadingMin != leadingMin || split.trailingMin != trailingMin {
            split.leadingMin = leadingMin
            split.trailingMin = trailingMin
            split.needsLayout = true
        }
        if !showsTrailing, !c.trailing.isHidden {
            c.savedPosition = c.leading.frame.width
            c.trailing.isHidden = true
            split.needsLayout = true
        } else if showsTrailing, c.trailing.isHidden {
            c.trailing.isHidden = false
            split.setPosition(split.clamped(c.savedPosition ?? (split.bounds.width - split.dividerThickness) / 2), ofDividerAt: 0)
        }
    }
}
