import DreamAtlasCore
@testable import DreamAtlasDocument
import Foundation
import PDFKit
import Testing

@MainActor @Test func pdfKeepsCaptionsLinksAndFootnoteOnTheReferencePage() throws {
    var linked = StoryStyle()
    linked.link = "https://example.com/letter"
    let image = try sampleImage()
    let draft = DreamDraft(title: "La casa sul molo", images: [image], richStory: StoryDocument(runs: [
        .text("Una lettera sul molo", linked),
        .note(StoryNote(text: "Nota sintetica della prima pagina.")),
        .text("\n", StoryStyle()), .image(image.id), .text("\nDopo la fotografia.", StoryStyle())
    ]))
    let pdf = try StoryPrintDocument.pdf(for: draft, limits: .defaults, locale: Locale(identifier: "it_IT"))
    let document = try #require(PDFDocument(data: pdf))
    #expect(document.pageCount == 1)
    let page = try #require(document.page(at: 0))
    let contents = try #require(page.string)
    #expect(contents.contains("La casa sul molo"))
    #expect(contents.contains(image.caption))
    #expect(contents.contains("Dopo la fotografia."))
    #expect(contents.contains("Nota sintetica della prima pagina."))
    #expect(page.annotations.contains { ($0.action as? PDFActionURL)?.url == URL(string: "https://example.com/letter") })
    let note = try #require(document.findString("Nota sintetica della prima pagina.", withOptions: []).first)
    let body = try #require(document.findString("Una lettera sul molo", withOptions: []).first)
    #expect(note.bounds(for: page).maxY < body.bounds(for: page).minY)
    #expect(note.bounds(for: page).minY >= StoryLimits.defaults.printMargin - 2)
    #expect(try StoryPrintDocument.printOperation(for: pdf, limits: .defaults).showsPrintPanel)
}

@MainActor @Test func longFootnotesAndBodyContinueWithoutLosingTheirEnds() throws {
    let body = String(repeating: "Una notte comparve un ponte di carta sopra il fiume.\n", count: 100)
    let longNote = String(repeating: "Dettagli della nota sintetica, " , count: 300) + "ultimo rigo della nota"
    let draft = DreamDraft(title: "Il ponte", richStory: StoryDocument(runs: [
        .text("Apertura", StoryStyle()), .note(StoryNote(text: longNote)),
        .text("\n" + body + "ultima riga del racconto", StoryStyle())
    ]))
    let data = try StoryPrintDocument.pdf(for: draft, limits: .defaults, locale: Locale(identifier: "it_IT"))
    let document = try #require(PDFDocument(data: data))
    #expect(document.pageCount > 2)
    let text = try #require(document.string)
    #expect(text.contains("ultimo rigo della nota"))
    #expect(text.contains("ultima riga del racconto"))
    #expect(text.contains("1. (continua)"))
    let words = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    #expect(words.components(separatedBy: "Dettagli della nota sintetica").count == 301)
}

@MainActor @Test func aShortNoteStartsOnThePageEvenAfterALongNote() throws {
    let long = StoryNote(text: String(repeating: "Nota sintetica con molte righe. ", count: 250))
    let short = StoryNote(text: "La seconda nota inizia qui.")
    let draft = DreamDraft(title: "Due richiami", richStory: StoryDocument(runs: [
        .text("Parole", StoryStyle()), .note(long), .text(" e altre parole", StoryStyle()), .note(short)
    ]))
    let data = try StoryPrintDocument.pdf(for: draft, limits: .defaults, locale: Locale(identifier: "it_IT"))
    let pdf = try #require(PDFDocument(data: data))
    let first = try #require(pdf.page(at: 0)?.string)
    #expect(first.contains("2. La seconda nota inizia qui."))
    #expect(pdf.pageCount > 1)
}

func sampleImage() throws -> DreamImage {
    let png = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNwaPgPAALDAcBv0mA2AAAAAElFTkSuQmCC"
    return DreamImage(data: try #require(Data(base64Encoded: png)), caption: "Il molo al tramonto")
}
