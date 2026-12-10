import DreamAtlasCore
import Foundation

struct BlogStoryHTML {
    let italian: Bool
    private var notes: [StoryNote] = []
    private var blocks: [String] = []
    private var line: [String] = []
    private var paragraphStyle: StoryStyle?

    init(italian: Bool) { self.italian = italian }

    mutating func render(_ story: StoryDocument, pictures: [UUID: BlogPicture]) -> String {
        for run in story.runs {
            switch run {
            case let .text(text, style):
                let pieces = text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
                for (index, piece) in pieces.enumerated() {
                    if index > 0 { finishLine(allowBlank: true) }
                    if !piece.isEmpty {
                        if paragraphStyle == nil { paragraphStyle = style }
                        line.append(inline(String(piece), style: style))
                    }
                }
            case let .image(id):
                guard let picture = pictures[id] else { continue }
                finishLine()
                let caption = escape(picture.caption)
                let label = caption.isEmpty ? (italian ? "Immagine del sogno" : "Dream image") : ""
                let figcaption = caption.isEmpty ? "" : "<figcaption>\(caption)</figcaption>"
                let placement = story.placement(of: id)
                let attributes = placement == .block ? "" : " class=\"figure-\(placement.rawValue)\""
                let sizes = placement == .block ? "(max-width: 46rem) 100vw, 46rem" : "(max-width: 34rem) 100vw, 15rem"
                let source = picture.attributes(root: "../", sizes: sizes)
                blocks.append("<figure\(attributes)><img \(source) alt=\"\(label)\" loading=\"lazy\">\(figcaption)</figure>")
            case let .note(note):
                notes.append(note)
                let n = notes.count
                let label = italian ? "Nota \(n)" : "Footnote \(n)"
                line.append("<sup><a id=\"note-ref-\(n)\" href=\"#note-\(n)\" aria-label=\"\(label)\">[\(n)]</a></sup>")
            }
        }
        finishLine()
        if !notes.isEmpty { blocks.append(footnotes()) }
        return blocks.joined(separator: "\n")
    }

    private mutating func finishLine(allowBlank: Bool = false) {
        if line.isEmpty {
            if allowBlank, blocks.last?.hasPrefix("<figure") != true, !blocks.isEmpty {
                blocks.append("<div class=\"blank\" aria-hidden=\"true\"></div>")
            }
        } else {
            let style = paragraphStyle ?? StoryStyle()
            let alignment = style.alignment == .justified ? "justify" : style.alignment.rawValue
            let paragraph = "<p class=\"align-\(alignment)\">\(line.joined())</p>"
            blocks.append(style.quote ? "<blockquote>\(paragraph)</blockquote>" : paragraph)
        }
        line.removeAll(keepingCapacity: true)
        paragraphStyle = nil
    }

    private func inline(_ text: String, style: StoryStyle) -> String {
        var content = escape(text)
        if style.bold { content = "<strong>\(content)</strong>" }
        if style.italic { content = "<em>\(content)</em>" }
        if style.underline { content = "<u>\(content)</u>" }
        switch style.baseline {
        case .normal: break
        case .superscript: content = "<sup>\(content)</sup>"
        case .subscriptText: content = "<sub>\(content)</sub>"
        }
        if let size = style.fontSize, StoryStyle.fontSizes.contains(size) {
            content = "<span style=\"font-size:\(size)pt\">\(content)</span>"
        }
        if let link = style.link.flatMap(StoryWebLink.url) {
            content = "<a href=\"\(escape(link.absoluteString))\" rel=\"noopener noreferrer\">\(content)</a>"
        }
        return content
    }

    private func footnotes() -> String {
        let title = italian ? "Note" : "Footnotes"
        let rows = notes.enumerated().map { index, note in
            let n = index + 1
            let label = italian ? "Torna al richiamo \(n)" : "Back to reference \(n)"
            return "<li id=\"note-\(n)\">\(escape(note.text)) <a href=\"#note-ref-\(n)\" aria-label=\"\(label)\">↩</a></li>"
        }
        return "<section class=\"notes\" aria-labelledby=\"notes-title\"><h2 id=\"notes-title\">\(title)</h2><ol>\(rows.joined())</ol></section>"
    }
}
