import DreamAtlasCore
import Foundation
import Testing

@Test func storyUsesPlainProjectionForSearchAndHashtags() throws {
    let style = StoryStyle()
    let doc = StoryDocument(runs: [
        .text("Nel sogno #ci", style), .text("ttà.", style), .note(StoryNote(text: "Un riferimento"))
    ])
    let draft = try DreamDraft(title: "Il molo", body: "Versione vecchia", richStory: doc).validated(limits: .defaults)
    let summary = DreamEntry(id: UUID(), dream: draft, revision: 1).summary
    #expect(draft.body == "Nel sogno #città.")
    #expect(summary.tags == ["città"])
    #expect(summary.matches("nel sogno", locale: Locale(identifier: "it")))
    #expect(!summary.matches("riferimento", locale: Locale(identifier: "it")))
}

@Test(arguments: [
    "file:///tmp/secret", "javascript:alert(1)", "ftp://example.com", "https:///unreachable",
    "https://user:password@example.com", "https://exa mple.com", "https://example.com/\npath"
])
func rejectsNonWebLinksAndCredentials(_ input: String) {
    #expect(StoryWebLink.url(input) == nil)
}

@Test func validatesReferencesAndRoundTripsAFormattedDocument() throws {
    let note = StoryNote(text: "Abitavo su una stella.")
    let story = StoryDocument(runs: [.text("Testo sintetico", StoryStyle()), .note(note)])
    let data = try story.encoded(limits: .defaults)
    #expect(try StoryDocument.decode(data, images: [], limits: .defaults) == story)
    let duplicateNote = StoryDocument(runs: [.note(note), .note(note)])
    #expect(throws: JournalError.invalidStory) { try duplicateNote.validate(images: [], limits: .defaults) }
    let unknownImage = StoryDocument(runs: [.image(UUID())])
    #expect(throws: JournalError.invalidStory) { try unknownImage.validate(images: [], limits: .defaults) }
    let missingNote = StoryDocument(runs: [.note(StoryNote(text: " "))])
    #expect(throws: JournalError.invalidNote) { try missingNote.validate(images: [], limits: .defaults) }
}
