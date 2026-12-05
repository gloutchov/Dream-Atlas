import AppKit
import DreamAtlasCore

extension NSAttributedString.Key {
    static let storyStyle = Self("DreamAtlas.storyStyle")
    static let storyItem = Self("DreamAtlas.storyItem")
    static let storyNoteID = Self("DreamAtlas.noteID")
    static let storyNumber = Self("DreamAtlas.noteNumber")
}

private final class StoryStyleValue: NSObject {
    let style: StoryStyle

    init(_ style: StoryStyle) { self.style = style }

    override func isEqual(_ object: Any?) -> Bool {
        (object as? StoryStyleValue)?.style == style
    }

    override var hash: Int { 0 }
}

enum StoryItem {
    case image(DreamImage, StoryImagePlacement)
    case note(StoryNote)
}

final class StoryItemValue: NSObject {
    let item: StoryItem
    let floatingImage: NSImage?

    init(_ item: StoryItem, floatingImage: NSImage? = nil) {
        self.item = item
        self.floatingImage = floatingImage
    }
}

@MainActor
enum StoryPresentation {
    static func style(from attributes: [NSAttributedString.Key: Any]) -> StoryStyle {
        (attributes[.storyStyle] as? StoryStyleValue)?.style ?? StoryStyle()
    }

    static func attributes(_ style: StoryStyle, limits: StoryLimits, paper: Bool = false) -> [NSAttributedString.Key: Any] {
        let size = CGFloat(style.fontSize ?? limits.defaultFontSize)
        let fontSize = style.baseline == .normal ? size : size * 0.72
        let base = NSFont.systemFont(ofSize: fontSize, weight: style.bold ? .bold : .regular)
        let font: NSFont
        if style.italic || style.quote {
            let descriptor = base.fontDescriptor.withSymbolicTraits(base.fontDescriptor.symbolicTraits.union(.italic))
            font = NSFont(descriptor: descriptor, size: fontSize) ?? base
        } else {
            font = base
        }
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 3
        switch style.alignment {
        case .left: paragraph.alignment = .left
        case .center: paragraph.alignment = .center
        case .right: paragraph.alignment = .right
        case .justified: paragraph.alignment = .justified
        }
        if style.quote {
            paragraph.firstLineHeadIndent = 22
            paragraph.headIndent = 22
            paragraph.tailIndent = -12
        }
        var attributes: [NSAttributedString.Key: Any] = [
            .font: font, .paragraphStyle: paragraph, .storyStyle: StoryStyleValue(style),
            .foregroundColor: paper ? NSColor.black : NSColor.labelColor
        ]
        if style.underline { attributes[.underlineStyle] = NSUnderlineStyle.single.rawValue }
        if style.baseline == .superscript { attributes[.baselineOffset] = size * 0.34 }
        if style.baseline == .subscriptText { attributes[.baselineOffset] = -size * 0.23 }
        if let link = style.link.flatMap(StoryWebLink.url) {
            attributes[.link] = link
            if paper {
                attributes[.foregroundColor] = NSColor(srgbRed: 0.02, green: 0.24, blue: 0.55, alpha: 1)
                attributes[.underlineStyle] = NSUnderlineStyle.single.rawValue
            }
        }
        return attributes
    }

    static func render(_ draft: DreamDraft, limits: StoryLimits) -> NSAttributedString {
        let output = NSMutableAttributedString()
        let images = Dictionary(draft.images.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var number = 0
        for run in draft.story.runs {
            switch run {
            case let .text(value, style):
                output.append(NSAttributedString(string: value, attributes: attributes(style, limits: limits)))
            case let .image(id):
                if let image = images[id] {
                    output.append(imageRun(image, placement: draft.story.placement(of: id), limits: limits))
                }
            case let .note(note):
                number += 1
                output.append(noteRun(note, number: number, limits: limits))
            }
        }
        return output
    }

    static func read(_ source: NSAttributedString) -> (story: StoryDocument, images: [DreamImage]) {
        var runs: [StoryRun] = []
        var images: [DreamImage] = []
        var placements: [UUID: StoryImagePlacement] = [:]
        var seenImages: Set<UUID> = []
        var seenNotes: Set<UUID> = []
        let string = source.string as NSString
        source.enumerateAttributes(in: NSRange(location: 0, length: source.length)) { attributes, range, _ in
            if let value = attributes[.storyItem] as? StoryItemValue {
                switch value.item {
                case let .image(image, placement) where seenImages.insert(image.id).inserted:
                    images.append(image)
                    if placement != .block { placements[image.id] = placement }
                    runs.append(.image(image.id))
                case let .note(note) where seenNotes.insert(note.id).inserted:
                    runs.append(.note(note))
                default: break
                }
            } else {
                let text = string.substring(with: range)
                let style = style(from: attributes)
                if case let .text(previous, previousStyle) = runs.last, previousStyle == style {
                    runs[runs.count - 1] = .text(previous + text, style)
                } else {
                    runs.append(.text(text, style))
                }
            }
        }
        return (StoryDocument(runs: runs, imagePlacements: placements), images)
    }

    static func imageRun(_ image: DreamImage, placement: StoryImagePlacement = .block,
                         limits: StoryLimits) -> NSAttributedString {
        let attachment = NSTextAttachment()
        let original = NSImage(data: image.data)
        if let original {
            let display: NSImage
            if placement == .block {
                display = captionedImage(original, caption: image.caption, width: 240, height: 245)
            } else {
                display = NSImage(size: NSSize(width: 1, height: 1), flipped: true) { _ in true }
            }
            if !image.caption.isEmpty { display.accessibilityDescription = image.caption }
            attachment.attachmentCell = NSTextAttachmentCell(imageCell: display)
        }
        let item = StoryItemValue(.image(image, placement), floatingImage: placement == .block ? nil : original)
        return objectRun(attachment, item: item, limits: limits)
    }

    static func captionedImage(_ original: NSImage, caption text: String, width: CGFloat,
                              height: CGFloat) -> NSImage {
        let fitted = imageSize(original.size, width: width, height: height)
        let displayWidth = text.isEmpty ? fitted.width : max(fitted.width, min(200, width))
        let caption = NSAttributedString(string: text, attributes: [
            .font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.secondaryLabelColor
        ])
        let options: NSString.DrawingOptions = [.usesLineFragmentOrigin, .usesFontLeading]
        let captionHeight = text.isEmpty ? 0 : ceil(caption.boundingRect(
            with: NSSize(width: displayWidth, height: .greatestFiniteMagnitude), options: options
        ).height) + 6
        let displaySize = NSSize(width: displayWidth, height: fitted.height + captionHeight)
        return NSImage(size: displaySize, flipped: true) { _ in
            original.draw(in: NSRect(origin: .zero, size: fitted), from: .zero, operation: .sourceOver,
                          fraction: 1, respectFlipped: true, hints: nil)
            if captionHeight > 0 {
                caption.draw(with: NSRect(x: 0, y: fitted.height + 5, width: displayWidth, height: captionHeight),
                             options: options)
            }
            return true
        }
    }

    static func noteRun(_ note: StoryNote, number: Int, limits: StoryLimits) -> NSAttributedString {
        let attachment = NSTextAttachment()
        let marker = NSAttributedString(string: String(number), attributes: [
            .font: NSFont.systemFont(ofSize: 10, weight: .semibold), .foregroundColor: NSColor.linkColor
        ])
        let size = NSSize(width: ceil(marker.size().width) + 2, height: ceil(marker.size().height) + 5)
        let display = NSImage(size: size, flipped: true) { _ in
            marker.draw(at: .zero)
            return true
        }
        display.accessibilityDescription = String(number)
        attachment.attachmentCell = NSTextAttachmentCell(imageCell: display)
        let output = NSMutableAttributedString(attributedString: objectRun(attachment, item: StoryItemValue(.note(note)), limits: limits))
        output.addAttribute(.storyNumber, value: number, range: NSRange(location: 0, length: 1))
        return output
    }

    static func imageSize(_ size: CGSize, width: CGFloat, height: CGFloat) -> CGSize {
        guard size.width > 0, size.height > 0 else { return CGSize(width: width, height: height) }
        let scale = min(width / size.width, height / size.height)
        return CGSize(width: max(1, size.width * scale), height: max(1, size.height * scale))
    }

    private static func objectRun(_ attachment: NSTextAttachment, item: StoryItemValue, limits: StoryLimits) -> NSAttributedString {
        let output = NSMutableAttributedString(attachment: attachment)
        var attrs = attributes(StoryStyle(), limits: limits)
        attrs[.storyItem] = item
        output.addAttributes(attrs, range: NSRange(location: 0, length: 1))
        return output
    }
}
