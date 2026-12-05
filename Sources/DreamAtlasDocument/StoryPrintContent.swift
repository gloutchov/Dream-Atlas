import AppKit
import DreamAtlasCore

@MainActor
enum StoryPrintContent {
    static func mainText(_ draft: DreamDraft, limits: StoryLimits, locale: Locale, width: CGFloat,
                         imageHeight: CGFloat) -> NSAttributedString {
        let output = NSMutableAttributedString()
        var title = StoryStyle()
        title.bold = true
        title.fontSize = 25
        var date = StoryStyle()
        date.fontSize = 10
        output.append(paper(draft.title + "\n", style: title, limits: limits))
        output.append(paper(DreamDay.formatted(draft.date, locale: locale) + "\n\n", style: date, limits: limits))
        let images = Dictionary(draft.images.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var number = 0
        for run in draft.story.runs {
            switch run {
            case let .text(value, style):
                output.append(paper(value, style: style, limits: limits))
            case let .image(id):
                guard let image = images[id], let original = NSImage(data: image.data) else { continue }
                if !output.string.hasSuffix("\n") { output.append(paper("\n", limits: limits)) }
                original.size = StoryPresentation.imageSize(original.size, width: width, height: imageHeight)
                let attachment = NSTextAttachment()
                attachment.attachmentCell = NSTextAttachmentCell(imageCell: original)
                output.append(NSAttributedString(attachment: attachment))
                if !image.caption.isEmpty {
                    var caption = StoryStyle()
                    caption.fontSize = 11
                    caption.italic = true
                    output.append(paper("\n" + image.caption, style: caption, limits: limits))
                }
            case let .note(note):
                number += 1
                var style = StoryStyle()
                style.baseline = .superscript
                let marker = NSMutableAttributedString(attributedString: paper(String(number), style: style, limits: limits))
                marker.addAttribute(.storyNoteID, value: note.id as NSUUID, range: NSRange(location: 0, length: marker.length))
                output.append(marker)
            }
        }
        return output
    }

    static func footnote(_ note: StoryNote, number: Int, limits: StoryLimits) -> NSAttributedString {
        var style = StoryStyle()
        style.fontSize = 10
        let body = NSMutableAttributedString(attributedString: paper(note.text, style: style, limits: limits))
        style.bold = true
        body.insert(paper(String(number) + ". ", style: style, limits: limits), at: 0)
        return body
    }

    static func continuation(number: Int, limits: StoryLimits, locale: Locale) -> NSAttributedString {
        var style = StoryStyle()
        style.fontSize = 10
        style.italic = true
        let label = locale.language.languageCode?.identifier == "it" ? " (continua)" : " (continued)"
        return paper(String(number) + "." + label, style: style, limits: limits)
    }

    private static func paper(_ text: String, style: StoryStyle = StoryStyle(), limits: StoryLimits) -> NSAttributedString {
        NSAttributedString(string: text, attributes: StoryPresentation.attributes(style, limits: limits, paper: true))
    }
}
