import AppKit
import DreamAtlasCore

final class StoryTextContainer: NSTextContainer {
    struct Exclusion: Equatable {
        let start: Int
        let rect: CGRect
    }

    var imageExclusions: [Exclusion] = [] {
        didSet {
            if oldValue != imageExclusions { layoutManager?.textContainerChangedGeometry(self) }
        }
    }

    override func lineFragmentRect(forProposedRect proposedRect: NSRect, at characterIndex: Int,
                                   writingDirection baseWritingDirection: NSWritingDirection,
                                   remaining remainingRect: UnsafeMutablePointer<NSRect>?) -> NSRect {
        let line = super.lineFragmentRect(forProposedRect: proposedRect, at: characterIndex,
                                          writingDirection: baseWritingDirection, remaining: remainingRect)
        var left = line.minX
        var right = line.maxX
        // A line can be proposed twice at different heights, especially when it
        // contains an attachment. Use its starting character and top edge.
        for exclusion in imageExclusions where characterIndex >= exclusion.start
            && line.minY >= exclusion.rect.minY && line.minY < exclusion.rect.maxY {
            if exclusion.rect.minX <= line.minX { left = max(left, exclusion.rect.maxX) }
            else { right = min(right, exclusion.rect.minX) }
        }
        return CGRect(x: left, y: line.minY, width: max(0, right - left), height: line.height)
    }
}

@MainActor
final class StoryImageLayout {
    struct Picture {
        let anchor: NSRange
        let image: NSImage
        let frame: CGRect
    }

    private(set) var pictures: [Picture] = []

    func update(in view: NSTextView) {
        guard let storage = view.textStorage, let layout = view.layoutManager,
              let container = view.textContainer as? StoryTextContainer else { return }
        var anchors: [(NSRange, DreamImage, StoryImagePlacement, NSImage)] = []
        storage.enumerateAttribute(.storyItem, in: NSRange(location: 0, length: storage.length)) { value, range, _ in
            guard let item = value as? StoryItemValue, let original = item.floatingImage,
                  case let .image(image, placement) = item.item else { return }
            anchors.append((range, image, placement, original))
        }

        container.imageExclusions = []
        pictures.removeAll(keepingCapacity: true)
        let width = container.size.width
        guard width >= 2 else { return }

        let gap: CGFloat = 12
        let string = storage.string as NSString
        var exclusions: [StoryTextContainer.Exclusion] = []
        for (range, image, placement, original) in anchors {
            let paragraph = string.paragraphRange(for: range)
            // An image on its own line starts beside the following paragraph.
            let index = paragraph.location == range.location && NSMaxRange(paragraph) == NSMaxRange(range) + 1
                && NSMaxRange(paragraph) < string.length ? NSMaxRange(paragraph) : range.location
            layout.ensureLayout(forCharacterRange: NSRange(location: index, length: 1))
            let glyph = layout.glyphIndexForCharacter(at: index)
            var lineGlyphs = NSRange()
            let line = layout.lineFragmentRect(forGlyphAt: glyph, effectiveRange: &lineGlyphs)
            let firstCharacter = lineGlyphs.length == 0 ? index : layout.characterIndexForGlyph(at: lineGlyphs.location)
            let display = StoryPresentation.captionedImage(original, caption: image.caption,
                                                           width: min(width * 0.38, 210), height: 245)
            let previousBottom = exclusions.last?.rect.maxY ?? 0
            let y = max(line.minY, previousBottom)
            let x = placement == .left ? 0 : width - display.size.width
            let frame = CGRect(x: x, y: y, width: display.size.width, height: display.size.height)
            let exclusion = CGRect(x: placement == .left ? 0 : x - gap, y: y,
                                   width: frame.width + gap, height: frame.height + gap)
            pictures.append(Picture(anchor: range, image: display, frame: frame))
            exclusions.append(.init(start: firstCharacter, rect: exclusion))
            container.imageExclusions = exclusions
        }
    }
}
