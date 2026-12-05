import AppKit
import DreamAtlasCore
import PDFKit

@MainActor
package enum StoryPrintDocument {
    package static func pdf(for draft: DreamDraft, limits: StoryLimits, locale: Locale) throws -> Data {
        let size = CGSize(width: limits.paperWidth, height: limits.paperHeight)
        let margin = limits.printMargin
        let usableWidth = size.width - 2 * margin
        let usableHeight = size.height - 2 * margin
        let body = StoryPrintTextLayout(StoryPrintContent.mainText(
            draft, limits: limits, locale: locale, width: usableWidth, imageHeight: usableHeight * 0.45
        ), width: usableWidth)
        let notes = Dictionary(draft.story.notes.enumerated().map { index, note in
            let number = index + 1
            let layout = StoryPrintTextLayout(StoryPrintContent.footnote(note, number: number, limits: limits),
                                             width: usableWidth)
            let continuation = StoryPrintTextLayout(
                StoryPrintContent.continuation(number: number, limits: limits, locale: locale), width: usableWidth
            )
            return (note.id, NoteCursor(layout: layout, continuation: continuation))
        }, uniquingKeysWith: { first, _ in first })
        let pages = try paginate(body: body, notes: notes, height: usableHeight)
        let data = NSMutableData()
        var media = CGRect(origin: .zero, size: size)
        guard let consumer = CGDataConsumer(data: data), let context = CGContext(consumer: consumer, mediaBox: &media, nil) else {
            throw JournalError.exportFailed
        }
        for page in pages { draw(page, body: body, context: context, size: size, margin: margin) }
        context.closePDF()
        return data as Data
    }

    package static func printOperation(for data: Data, limits: StoryLimits) throws -> NSPrintOperation {
        guard let document = PDFDocument(data: data),
              let info = NSPrintInfo.shared.copy() as? NSPrintInfo else { throw JournalError.exportFailed }
        info.paperSize = NSSize(width: limits.paperWidth, height: limits.paperHeight)
        info.topMargin = 0
        info.bottomMargin = 0
        info.leftMargin = 0
        info.rightMargin = 0
        guard let operation = document.printOperation(for: info, scalingMode: .pageScaleDownToFit, autoRotate: true) else {
            throw JournalError.exportFailed
        }
        operation.showsPrintPanel = true
        return operation
    }

    @MainActor private struct NoteCursor {
        let layout: StoryPrintTextLayout
        let continuation: StoryPrintTextLayout
        var next = 0

        var heading: StoryPrintTextLayout? { next == 0 ? nil : continuation }
        var headingHeight: CGFloat { heading?.height(of: 0..<continuation.lines.count) ?? 0 }
        var remainingHeight: CGFloat { headingHeight + layout.height(of: next..<layout.lines.count) }
        var firstLineHeight: CGFloat { headingHeight + layout.height(of: next..<(next + 1)) }
    }

    private struct NoteSlice {
        let layout: StoryPrintTextLayout
        let heading: StoryPrintTextLayout?
        let lines: Range<Int>
    }

    private struct Page {
        let body: Range<Int>
        let notes: [NoteSlice]
        let noteHeight: CGFloat
    }

    private static let noteGap: CGFloat = 7
    private static let dividerGap: CGFloat = 10

    private static func paginate(body: StoryPrintTextLayout, notes: [UUID: NoteCursor],
                                 height: CGFloat) throws -> [Page] {
        var pages: [Page] = []
        var pending: [NoteCursor] = []
        var firstLine = 0
        let maxFooter = height * 0.42
        while firstLine < body.lines.count || !pending.isEmpty {
            var remainingHeight = pending.reduce(CGFloat.zero) { $0 + $1.remainingHeight + noteGap }
            var nextLine = firstLine
            while nextLine < body.lines.count {
                let cursors = body.lines[nextLine].noteIDs.compactMap { notes[$0] }
                let addedHeight = cursors.reduce(CGFloat.zero) { $0 + $1.remainingHeight + noteGap }
                let footer = min(maxFooter, remainingHeight + addedHeight)
                let reserved = footer > 0 ? footer + dividerGap : 0
                guard body.height(of: firstLine..<(nextLine + 1)) + reserved <= height else { break }
                pending.append(contentsOf: cursors)
                remainingHeight += addedHeight
                nextLine += 1
            }
            let bodyRange = firstLine..<nextLine
            // After the body ends, long notes may use a full continuation page.
            let available = bodyRange.isEmpty ? height - dividerGap : maxFooter
            let (slices, occupied) = takeFootnotes(from: &pending, available: available)
            guard !bodyRange.isEmpty || !slices.isEmpty else { throw JournalError.exportFailed }
            pages.append(Page(body: bodyRange, notes: slices, noteHeight: occupied))
            firstLine = nextLine
        }
        return pages
    }

    private static func takeFootnotes(from pending: inout [NoteCursor], available: CGFloat) -> ([NoteSlice], CGFloat) {
        var slices: [NoteSlice] = []
        var continuations: [NoteCursor] = []
        var occupied: CGFloat = 0
        var remainingFirstLines = pending.reduce(CGFloat.zero) { $0 + $1.firstLineHeight + noteGap }
        for var cursor in pending {
            let firstLine = cursor.firstLineHeight
            remainingFirstLines -= firstLine + noteGap
            let gap = slices.isEmpty ? 0 : noteGap
            let space = available - occupied - gap
            guard firstLine <= space else {
                continuations.append(cursor)
                continue
            }
            // Leave room for the start of later notes when a long note spans pages.
            let maximum = max(firstLine, space - remainingFirstLines)
            var next = cursor.next + 1
            while next < cursor.layout.lines.count,
                  cursor.headingHeight + cursor.layout.height(of: cursor.next..<(next + 1)) <= maximum {
                next += 1
            }
            let selected = cursor.next..<next
            slices.append(NoteSlice(layout: cursor.layout, heading: cursor.heading, lines: selected))
            occupied += gap + cursor.headingHeight + cursor.layout.height(of: selected)
            if next < cursor.layout.lines.count {
                cursor.next = next
                continuations.append(cursor)
            }
        }
        pending = continuations
        return (slices, occupied)
    }

    private static func draw(_ page: Page, body: StoryPrintTextLayout, context: CGContext,
                             size: CGSize, margin: CGFloat) {
        context.beginPDFPage(nil)
        context.saveGState()
        context.translateBy(x: 0, y: size.height)
        context.scaleBy(x: 1, y: -1)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
        let origin = CGPoint(x: margin, y: margin)
        body.draw(page.body, at: origin)
        if !page.notes.isEmpty {
            var y = size.height - margin - page.noteHeight
            context.setStrokeColor(gray: 0.45, alpha: 1)
            context.setLineWidth(0.5)
            context.move(to: CGPoint(x: margin, y: y - 5))
            context.addLine(to: CGPoint(x: margin + 86, y: y - 5))
            context.strokePath()
            for note in page.notes {
                if let heading = note.heading {
                    heading.draw(0..<heading.lines.count, at: CGPoint(x: margin, y: y))
                    y += heading.height(of: 0..<heading.lines.count)
                }
                note.layout.draw(note.lines, at: CGPoint(x: margin, y: y))
                y += note.layout.height(of: note.lines) + noteGap
            }
        }
        NSGraphicsContext.restoreGraphicsState()
        context.restoreGState()
        for (url, rect) in body.links(in: page.body, at: origin) {
            context.setURL(url as CFURL, for: CGRect(x: rect.minX, y: size.height - rect.maxY,
                                                   width: rect.width, height: rect.height))
        }
        context.endPDFPage()
    }
}
