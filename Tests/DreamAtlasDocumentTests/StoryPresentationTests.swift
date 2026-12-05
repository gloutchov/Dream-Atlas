import AppKit
import DreamAtlasCore
@testable import DreamAtlasDocument
import Testing

@MainActor @Test func richTextAndNotesSurviveRenderingAndReading() {
    var style = StoryStyle()
    style.bold = true
    style.underline = true
    style.alignment = .justified
    style.baseline = .superscript
    style.fontSize = 24
    style.link = "https://example.com/letter"
    let note = StoryNote(text: "Un sogno di prova")
    let story = StoryDocument(runs: [.text("Lettera «blu»", style), .note(note)])
    let draft = DreamDraft(title: "Un sogno", richStory: story)
    let presented = StoryPresentation.render(draft, limits: .defaults)
    #expect(StoryPresentation.read(presented).story == story)
    #expect(presented.attribute(.link, at: 0, effectiveRange: nil) as? URL == URL(string: "https://example.com/letter"))
}

@MainActor @Test func nativeCommandsFormatTheSelectionAndMoveAnImage() throws {
    let controller = StoryTextController(limits: .defaults)
    let draft = DreamDraft(title: "Nuovo", body: "Prima riga\nSeconda")
    let scroll = controller.makeView(draft: draft, editable: true, label: "Racconto")
    let view = try #require(scroll.documentView as? NSTextView)
    let storage = try #require(view.textStorage)
    view.setSelectedRange(NSRange(location: 0, length: 10))
    controller.formatSelection { $0.bold = true; $0.underline = true }
    controller.formatParagraphs { $0.quote = true; $0.alignment = .center }
    try controller.setLink("https://example.com/frase", in: NSRange(location: 0, length: 10))
    let first = StoryPresentation.style(from: storage.attributes(at: 0, effectiveRange: nil))
    #expect(first.bold && first.underline && first.quote)
    #expect(first.alignment == .center)
    #expect(first.link == "https://example.com/frase")
    #expect(StoryPresentation.style(from: storage.attributes(at: 12, effectiveRange: nil)).alignment == .left)

    let image = try sampleImage()
    controller.insertImage(image, at: 11)
    #expect(StoryPresentation.read(storage).images == [image])
    controller.moveImage(image, to: 0)
    #expect(StoryPresentation.read(storage).story.runs.first == .image(image.id))
}

@MainActor @Test func nativeInputReplacesBothGuillemetsAndSupportsUndo() throws {
    let controller = StoryTextController(limits: .defaults)
    let scroll = controller.makeView(draft: DreamDraft(), editable: true, label: "Racconto")
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
                          styleMask: [.titled], backing: .buffered, defer: true)
    window.contentView = scroll
    let view = try #require(scroll.documentView as? NSTextView)
    window.makeFirstResponder(view)
    for input in ["<", "<", "Ciao", ">", ">"] {
        view.insertText(input, replacementRange: view.selectedRange())
        RunLoop.main.run(until: Date().addingTimeInterval(0.01))
    }
    #expect(view.string == "«Ciao»")
    let undo = try #require(view.undoManager)
    undo.undo()
    #expect(view.string == "«Ciao>")
}

@MainActor @Test func typingAfterANotePreservesTextAndNoteNumbering() throws {
    let controller = StoryTextController(limits: .defaults)
    let scroll = controller.makeView(draft: DreamDraft(title: "Post", body: "Al lago"), editable: true, label: "Racconto")
    let text = try #require(scroll.documentView as? NSTextView)
    let storage = try #require(text.textStorage)
    let first = StoryNote(text: "Prima nota in ordine di inserimento")
    let second = StoryNote(text: "Prima nota in ordine di lettura")
    controller.setNote(first, at: storage.length)
    text.insertText(" in primavera.", replacementRange: text.selectedRange())
    controller.setNote(second, at: 0)
    let result = StoryPresentation.read(storage)
    #expect(result.story.plainText == "Al lago in primavera.")
    #expect(result.story.notes == [second, first])
    #expect(storage.attribute(.storyNumber, at: 0, effectiveRange: nil) as? Int == 1)
    #expect(storage.attribute(.storyNumber, at: 8, effectiveRange: nil) as? Int == 2)
}
