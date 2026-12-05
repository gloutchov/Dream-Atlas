import AppKit

@MainActor
final class StoryPrintTextLayout {
    struct Line {
        let range: NSRange
        let top: CGFloat
        let bottom: CGFloat
        let noteIDs: [UUID]
    }

    private let storage: NSTextStorage
    private let layout = NSLayoutManager()
    private let container: NSTextContainer
    let lines: [Line]

    init(_ text: NSAttributedString, width: CGFloat) {
        storage = NSTextStorage(attributedString: text)
        container = NSTextContainer(size: CGSize(width: width, height: CGFloat.greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        storage.addLayoutManager(layout)
        layout.addTextContainer(container)
        layout.ensureLayout(for: container)
        let layout = self.layout
        let storage = self.storage
        var result: [Line] = []
        layout.enumerateLineFragments(forGlyphRange: layout.glyphRange(for: container)) { rect, used, _, glyphRange, _ in
            let chars = layout.characterRange(forGlyphRange: glyphRange, actualGlyphRange: nil)
            var notes: [UUID] = []
            storage.enumerateAttribute(.storyNoteID, in: chars) { value, _, _ in
                if let id = value as? UUID { notes.append(id) }
            }
            result.append(Line(range: glyphRange, top: rect.minY, bottom: max(rect.maxY, used.maxY), noteIDs: notes))
        }
        lines = result
    }

    func height(of range: Range<Int>) -> CGFloat {
        guard let last = range.last else { return 0 }
        return lines[last].bottom - lines[range.lowerBound].top
    }

    func draw(_ range: Range<Int>, at point: CGPoint) {
        guard let glyphs = glyphRange(of: range) else { return }
        let origin = CGPoint(x: point.x, y: point.y - lines[range.lowerBound].top)
        layout.drawBackground(forGlyphRange: glyphs, at: origin)
        layout.drawGlyphs(forGlyphRange: glyphs, at: origin)
    }

    func links(in range: Range<Int>, at point: CGPoint) -> [(URL, CGRect)] {
        guard let glyphs = glyphRange(of: range) else { return [] }
        let characters = layout.characterRange(forGlyphRange: glyphs, actualGlyphRange: nil)
        let top = lines[range.lowerBound].top
        var links: [(URL, CGRect)] = []
        storage.enumerateAttribute(.link, in: characters) { value, range, _ in
            guard let url = value as? URL else { return }
            let link = NSIntersectionRange(layout.glyphRange(forCharacterRange: range, actualCharacterRange: nil), glyphs)
            layout.enumerateEnclosingRects(forGlyphRange: link, withinSelectedGlyphRange: link, in: container) { rect, _ in
                links.append((url, rect.offsetBy(dx: point.x, dy: point.y - top)))
            }
        }
        return links
    }

    private func glyphRange(of range: Range<Int>) -> NSRange? {
        guard let last = range.last else { return nil }
        return NSUnionRange(lines[range.lowerBound].range, lines[last].range)
    }
}
