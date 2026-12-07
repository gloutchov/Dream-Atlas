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

@MainActor @Test(arguments: [StoryImagePlacement.left, .right])
func textReflowsAroundAPlacedImageAndReturnsToFullWidth(_ placement: StoryImagePlacement) throws {
    var image = try sampleImage()
    image.caption = "Immagine di prova"
    let style = StoryStyle()
    let text = String(repeating: "Nel sogno cammino tra le nuvole e attraverso un ponte. ", count: 36)
    let draft = DreamDraft(title: "Un sogno", images: [image],
                           richStory: StoryDocument(runs: [.image(image.id), .text("\n" + text, style)]))
    let controller = StoryTextController(limits: .defaults)
    let scroll = controller.makeView(draft: draft, editable: true, label: "Racconto")
    scroll.frame.size = CGSize(width: 640, height: 360)
    let view = try #require(scroll.documentView as? StoryTextView)
    view.setFrameSize(CGSize(width: 620, height: 340))
    let storage = try #require(view.textStorage)
    let layout = try #require(view.layoutManager)
    let container = try #require(view.textContainer)

    controller.setPlacement(placement, of: image)
    let picture = try #require(view.imageLayout.pictures.first)
    #expect(StoryPresentation.read(storage).story.placement(of: image.id) == placement)
    #expect(StoryPresentation.read(storage).story.plainText == "\n" + text)

    layout.ensureLayout(for: container)
    var beside: [CGRect] = []
    var below: [CGRect] = []
    layout.enumerateLineFragments(forGlyphRange: layout.glyphRange(for: container)) { rect, _, _, glyphs, _ in
        if glyphs.location < 2 { return }
        if rect.minY < picture.frame.maxY { beside.append(rect) }
        else { below.append(rect) }
    }
    #expect(beside.count >= 2)
    if placement == .left {
        #expect(beside.allSatisfy { $0.minX >= picture.frame.maxX })
    } else {
        #expect(beside.allSatisfy { $0.maxX <= picture.frame.minX })
    }
    #expect(below.contains { $0.width > picture.frame.width * 2 })

    view.setSelectedRange(NSRange(location: 0, length: 0))
    view.insertText("Un paragrafo in più.\n", replacementRange: view.selectedRange())
    let moved = try #require(view.imageLayout.pictures.first)
    #expect(moved.frame.minY > picture.frame.minY)
    view.setFrameSize(CGSize(width: 420, height: view.frame.height))
    let narrow = try #require(view.imageLayout.pictures.first)
    #expect(narrow.frame.width < picture.frame.width)
    if placement == .right { #expect(narrow.frame.maxX < picture.frame.maxX) }
    controller.setPlacement(.block, of: image)
    #expect(view.imageLayout.pictures.isEmpty && (container as? StoryTextContainer)?.imageExclusions.isEmpty == true)
    #expect(StoryPresentation.read(storage).story.placement(of: image.id) == .block)
}

@MainActor @Test func proofreadingReplacesOnlyTheSelectedPhraseAndCanBeUndone() throws {
    let controller = StoryTextController(limits: .defaults)
    let note = StoryNote(text: "Nota sintetica")
    let prefix = "🌙 Inizio. "
    var emphasis = StoryStyle()
    emphasis.bold = true
    let original = StoryDocument(runs: [
        .text(prefix, StoryStyle()), .text("Io o visto", emphasis),
        .text(" una casa. Fine.", StoryStyle()), .note(note)
    ])
    let scroll = controller.makeView(draft: DreamDraft(richStory: original), editable: true, label: "Racconto")
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 420, height: 320),
                          styleMask: [.titled], backing: .buffered, defer: true)
    window.contentView = scroll
    let view = try #require(scroll.documentView as? NSTextView)
    let storage = try #require(view.textStorage)
    window.makeFirstResponder(view)
    view.setSelectedRange(NSRange(location: prefix.utf16.count, length: "Io o visto una casa.".utf16.count))
    let excerpt = try #require(controller.selectedExcerpt())
    #expect(controller.selection.canProofread)
    #expect(excerpt.story.runs == [.text("Io o visto", emphasis), .text(" una casa.", StoryStyle())])
    let suggestion = StoryDocument(runs: [.text("Io ho visto", emphasis), .text(" una casa.", StoryStyle())])

    try controller.applyProofreading(suggestion, to: excerpt, bodyLimit: 256)
    #expect(StoryPresentation.read(storage).story.runs == [
        .text(prefix, StoryStyle()), .text("Io ho visto", emphasis),
        .text(" una casa. Fine.", StoryStyle()), .note(note)
    ])
    #expect(view.selectedRange() == NSRange(location: prefix.utf16.count + "Io ho visto una casa.".utf16.count, length: 0))
    let undo = try #require(view.undoManager)
    #expect(undo.canUndo)
    undo.undo()
    #expect(StoryPresentation.read(storage).story == original)
}

@MainActor @Test func proofreadingRejectsAttachmentsStaleSelectionsAndOversizedDrafts() throws {
    let controller = StoryTextController(limits: .defaults)
    let note = StoryNote(text: "Nota sintetica")
    let original = StoryDocument(runs: [.text("Luna blu", StoryStyle()), .note(note)])
    let scroll = controller.makeView(draft: DreamDraft(richStory: original), editable: true, label: "Racconto")
    let view = try #require(scroll.documentView as? NSTextView)
    let storage = try #require(view.textStorage)
    view.setSelectedRange(NSRange(location: 0, length: storage.length))
    #expect(!controller.selection.canProofread)
    #expect(controller.selectedExcerpt() == nil)

    view.setSelectedRange(NSRange(location: 0, length: 4))
    let excerpt = try #require(controller.selectedExcerpt())
    let suggestion = StoryDocument(runs: [.text("Pianeta", StoryStyle())])
    #expect(throws: JournalError.bodyTooLong) {
        try controller.applyProofreading(suggestion, to: excerpt, bodyLimit: original.plainText.utf8.count)
    }
    #expect(StoryPresentation.read(storage).story == original)

    view.insertText("Luna", replacementRange: NSRange(location: 0, length: 4))
    #expect(throws: JournalError.entryChanged) {
        try controller.applyProofreading(suggestion, to: excerpt, bodyLimit: 256)
    }
    #expect(StoryPresentation.read(storage).story == original)
}

@MainActor @Test func editorTextViewFollowsTheClipHeightWithoutLosingItsContents() throws {
    let controller = StoryTextController(limits: .defaults)
    let scroll = controller.makeView(draft: DreamDraft(body: "Un racconto breve."), editable: true, label: "Racconto")
    let view = try #require(scroll.documentView as? NSTextView)
    for height in [160.0, 410.0, 220.0] {
        scroll.setFrameSize(NSSize(width: 440, height: height))
        scroll.layoutSubtreeIfNeeded()
        #expect(view.frame.height >= scroll.contentSize.height)
        #expect(view.frame.height <= scroll.contentSize.height + 2)
        #expect(view.string == "Un racconto breve.")
    }
}
