import AppKit
@preconcurrency import CoreText    // CTFont is immutable
import SwiftTerm
import SwiftUI
import Synchronization
import TypoACP
import TypoKit

/// One window's terminal: a login shell in the project folder. The session keeps the view, so the shell goes on while
/// the bottom area is hidden; it starts when the terminal is first shown.
@MainActor @Observable final class TerminalSession: LocalProcessTerminalViewDelegate {
    private(set) var view: LocalProcessTerminalView?
    /// The shell exited; its last output stays on screen until a new one starts.
    private(set) var ended = false
    @ObservationIgnored private var clipboard: ClipboardGuard?
    @ObservationIgnored private var closing: CloseGuard?
    @ObservationIgnored private var styled = ""
    @ObservationIgnored private var launch: (() -> Void)?
    /// Every window's session, for the question on quit.
    private static let all = NSHashTable<TerminalSession>.weakObjects()

    /// The program in front in each open terminal, without the ones waiting at the prompt.
    static var runningPrograms: [String] { all.allObjects.compactMap(\.runningProgram) }

    func start(in folder: URL) {
        guard view == nil || ended else { return }
        let view = LocalProcessTerminalView(frame: NSRect(x: 0, y: 0, width: 640, height: 160))
        // Option types [ ] { } | \ @ ~ on German and many other keyboards; as Meta it would type none of them.
        view.optionAsMetaKey = false
        view.optionAsMetaKeyForFunctionalKeys = true
        view.processDelegate = self
        let guarded = ClipboardGuard(view: view)
        view.terminalDelegate = guarded
        clipboard = guarded
        view.glyphFallbackProvider = NerdFontSymbols.shared
        view.setAccessibilityLabel(String(localized: "Terminal"))
        let shell = ACPProcess.userShell
        var env = ProcessInfo.processInfo.environment
        env["TERM"] = "xterm-256color"
        env["COLORTERM"] = "truecolor"
        env["TERM_PROGRAM"] = "Typo"
        env["LANG"] = env["LANG"] ?? "en_US.UTF-8"    // an app opened from the Finder has none, and tools then garble umlauts
        // The leading "-" makes it a login shell, which reads the user's PATH like Terminal's does.
        launch = { [unowned view] in
            view.startProcess(executable: shell, environment: env.map { "\($0)=\($1)" }, execName: "-" + (shell as NSString).lastPathComponent,
                              currentDirectory: folder.path)
        }
        self.view = view
        ended = false
        styled = ""
        Self.all.add(self)
    }

    /// Starts the shell once the terminal has its size; a prompt drawn for another width would stay on screen.
    func laidOut() {
        launch?()
        launch = nil
    }

    /// Ends the shell and what runs in it, when the window closes.
    func close() {
        view?.removeFromSuperview()
        launch = nil
        view = nil    // the process ends with its view: SIGTERM, then SIGKILL
    }

    var runningProgram: String? {
        guard !ended, let process = view?.process, process.childfd >= 0 else { return nil }
        let group = tcgetpgrp(process.childfd)
        guard group > 0, group != process.shellPid else { return nil }
        var name = [CChar](repeating: 0, count: 64)
        return proc_name(group, &name, UInt32(name.count)) > 0 ? name.withUnsafeBufferPointer { String(cString: $0.baseAddress!) } : "?"
    }

    /// The window asks before it closes on a running program.
    fileprivate func guardClosing(of window: NSWindow) {
        guard !(window.delegate is CloseGuard) else { return }
        let g = CloseGuard(session: self, original: window.delegate)
        closing = g
        window.delegate = g
    }

    /// The editor's font and colors.
    func applyStyle() {
        guard let view else { return }
        let look = "\(Highlighter.revision) \(view.effectiveAppearance.name.rawValue)"
        guard look != styled else { return }
        styled = look
        let c = Highlighter.style.colors, font = Highlighter.baseFont
        view.effectiveAppearance.performAsCurrentDrawingAppearance {
            func fixed(_ color: NSColor) -> NSColor { NSColor(cgColor: color.cgColor) ?? color }    // SwiftTerm keeps what it reads once
            view.nativeForegroundColor = fixed(c.text)
            view.nativeBackgroundColor = fixed(c.background)
            view.caretColor = fixed(c.cursor)
            view.selectedTextBackgroundColor = fixed(c.selection)
            view.selectedTextForegroundColor = fixed(c.text)
        }
        view.font = font.isFixedPitch ? font : .monospacedSystemFont(ofSize: font.pointSize, weight: .regular)
    }

    func sizeChanged(source: LocalProcessTerminalView, newCols: Int, newRows: Int) {}
    func setTerminalTitle(source: LocalProcessTerminalView, title: String) {}
    func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {}
    func processTerminated(source: TerminalView, exitCode: Int32?) { if source === view { ended = true } }
    func processFailedToStart(source: TerminalView, error: LocalProcessError) { if source === view { ended = true } }
}

/// Sits between SwiftTerm and its view, which would hand the clipboard to any program that asks for it (OSC 52),
/// also one on a server over SSH. Programs may still copy to it.
@MainActor private final class ClipboardGuard: TerminalViewDelegate {
    weak var view: LocalProcessTerminalView?
    init(view: LocalProcessTerminalView) { self.view = view }

    func clipboardRead(source: TerminalView) -> Data? { nil }

    func clipboardCopy(source: TerminalView, content: Data) { view?.clipboardCopy(source: source, content: content) }
    func sizeChanged(source: TerminalView, newCols: Int, newRows: Int) { view?.sizeChanged(source: source, newCols: newCols, newRows: newRows) }
    func send(source: TerminalView, data: ArraySlice<UInt8>) { view?.send(source: source, data: data) }
    func requestOpenLink(source: TerminalView, request: TerminalLinkRequest) { view?.requestOpenLink(source: source, request: request) }
    func setTerminalTitle(source: TerminalView, title: String) {}
    func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {}
    func scrolled(source: TerminalView, position: Double) {}
    func rangeChanged(source: TerminalView, startY: Int, endY: Int) {}
}

/// The symbols of prompts such as Powerlevel10k and Starship, from a Nerd Font the user has installed. A cascade list
/// would be shorter, but macOS ignores it for these characters when the font is the system's monospaced one.
private final class NerdFontSymbols: TerminalGlyphFallbackProvider {
    static let shared = NerdFontSymbols()
    let generation: UInt64 = 0
    private let font: CTFont?
    private let sizes = Mutex<[CGFloat: CTFont]>([:])

    private init() {
        font = NSFontManager.shared.availableFontFamilies.first { $0.contains("Nerd Font") || $0.hasSuffix(" NF") }
            .map { CTFontCreateWithFontDescriptor(NSFontDescriptor(fontAttributes: [.family: $0]), 13, nil) }
    }

    func placementPolicy(for scalar: Unicode.Scalar) -> TerminalGlyphPlacementPolicy? {
        guard let font, scalar.properties.generalCategory == .privateUse else { return nil }
        var units = Array(String(scalar).utf16), glyphs = [CGGlyph](repeating: 0, count: units.count)
        return CTFontGetGlyphsForCharacters(font, &units, &glyphs, units.count) ? TerminalGlyphPlacementPolicy(placement: .icon) : nil
    }

    /// SwiftTerm wants the same instance for the same size.
    func fallbackFont(forPointSize size: CGFloat) -> CTFont? {
        guard let font else { return nil }
        return sizes.withLock { sizes in
            if let known = sizes[size] { return known }
            let made = CTFontCreateCopyWithAttributes(font, size, nil, nil)
            sizes[size] = made
            return made
        }
    }
}

/// SwiftUI owns the window's delegate and has no hook to keep a window open, so this one answers that question and
/// passes everything else on.
private final class CloseGuard: NSObject, NSWindowDelegate {
    private weak var session: TerminalSession?
    private weak var original: (any NSWindowDelegate)?

    init(session: TerminalSession, original: (any NSWindowDelegate)?) {
        self.session = session
        self.original = original
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        if let program = session?.runningProgram,
           !confirm("Close this window?", "Still running in the terminal and will be stopped: \(program)", ok: "Close Window") { return false }
        return original?.windowShouldClose?(sender) ?? true
    }

    override func responds(to selector: Selector!) -> Bool { super.responds(to: selector) || original?.responds(to: selector) == true }
    override func forwardingTarget(for selector: Selector!) -> Any? { original?.responds(to: selector) == true ? original : super.forwardingTarget(for: selector) }
}

/// Shows the session's terminal, which outlives this view.
struct TerminalPane: NSViewRepresentable {
    let session: TerminalSession
    /// Passed in, so that SwiftUI updates this view when a new shell brings a new one.
    let terminal: NSView?
    @ObservedObject private var settings = EditorSettingsObserver.shared
    @AppStorage(SettingsKey.editorFontSize) private var size = EditorStyle.defaultSize
    @AppStorage(SettingsKey.editorTheme) private var theme = "default"

    init(session: TerminalSession) {
        self.session = session
        terminal = session.view
    }

    func makeNSView(context: Context) -> TerminalContainer { TerminalContainer(session: session) }

    func updateNSView(_ container: TerminalContainer, context: Context) {
        EditorStyle.apply(size: size, theme: theme)    // also with no editor open
        container.show(terminal)
        session.applyStyle()
    }
}

final class TerminalContainer: NSView {
    private let session: TerminalSession

    init(session: TerminalSession) {
        self.session = session
        super.init(frame: .zero)
    }
    required init?(coder: NSCoder) { fatalError("not used") }

    func show(_ terminal: NSView?) {
        guard let terminal, terminal.superview !== self else { return }
        subviews.forEach { $0.removeFromSuperview() }
        addSubview(terminal)
        needsLayout = true
        focus()
    }

    override func layout() {
        super.layout()
        // Not while the pane has no size yet: the shell would start in a terminal of one column.
        guard bounds.width > 40, bounds.height > 40, let terminal = subviews.first else { return }
        terminal.frame = bounds.insetBy(dx: 6, dy: 4)
        session.laidOut()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard let window else { return }
        session.guardClosing(of: window)
        focus()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        session.applyStyle()
    }

    private func focus() {
        if let terminal = subviews.first { window?.makeFirstResponder(terminal) }
    }

    /// Control with a letter belongs to the shell. Menus see keys first, and Re-Indent (⌃I) would change the document.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if let terminal = subviews.first, window?.firstResponder === terminal,
           event.modifierFlags.intersection([.command, .control, .option]) == .control,
           event.charactersIgnoringModifiers?.first?.isLetter == true {
            terminal.keyDown(with: event)
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
}
