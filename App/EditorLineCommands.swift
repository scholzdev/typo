import AppKit
import TypoKit

extension EditorView.Coordinator {
    enum LineCommand { case moveUp, moveDown, duplicate, join, comment, shiftLeft, shiftRight }

    /// The line commands of the Format menu, as one undo step each; beeps where nothing applies.
    func perform(_ command: LineCommand) {
        guard !readOnly, let tv = textView, let buffer else { return NSSound.beep() }
        let sel = tv.selectedRange()
        let result: NSRange? = switch command {
        case .moveUp: buffer.moveLines(sel, up: true)
        case .moveDown: buffer.moveLines(sel, up: false)
        case .duplicate: buffer.duplicateLines(sel)
        case .join: buffer.joinLines(sel)
        case .comment: buffer.toggleComment(sel)
        case .shiftLeft: buffer.shiftLines(sel, right: false)
        case .shiftRight: buffer.shiftLines(sel, right: true)
        }
        guard let result else { return NSSound.beep() }
        selectProgrammatically(result, in: tv)
    }
}
