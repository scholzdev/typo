import Foundation

/// Where each line of a text starts, for turning many UTF-16 offsets into line numbers: building it reads the text
/// once, and each lookup is a binary search instead of a scan from the start.
public struct LineIndex: Sendable {
    /// The UTF-16 offset of every line's first character; the first line starts at 0.
    private let starts: [Int]
    public let length: Int

    public init(_ text: NSString) {
        var starts = [0]
        var i = 0
        while i < text.length {
            let r = text.range(of: "\n", options: .literal, range: NSRange(location: i, length: text.length - i))
            guard r.location != NSNotFound else { break }
            i = NSMaxRange(r)
            starts.append(i)
        }
        self.starts = starts
        self.length = text.length
    }

    /// The 1-based line of a UTF-16 offset: one more than the line breaks before it. Offsets past the end count as the end.
    public func line(at offset: Int) -> Int {
        let offset = min(max(offset, 0), length)
        var low = 0, high = starts.count          // the first start after `offset`
        while low < high {
            let mid = (low + high) / 2
            if starts[mid] <= offset { low = mid + 1 } else { high = mid }
        }
        return low
    }
}

extension Buffer {
    /// The 1-based line of a UTF-16 offset in the current text. The index is built once per version of the text
    /// (`lastSeq`, like the hayagriva parse), on the main actor: a few milliseconds for 40,000 lines.
    public func line(at offset: Int) -> Int {
        if let c = lineIndexCache, c.seq == lastSeq { return c.index.line(at: offset) }
        let index = LineIndex(storage.string as NSString)
        lineIndexCache = (lastSeq, index)
        return index.line(at: offset)
    }
}
