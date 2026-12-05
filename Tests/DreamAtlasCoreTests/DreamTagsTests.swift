import DreamAtlasCore
import Foundation
import Testing

@Test func findsUnicodeHashtagsAndCollapsesCaseAndCanonicalDuplicates() {
    let story = "Vidi (#CITTÀ), #citta\u{0300}, #citta, #月_2 e #Αθήνα. abc#ignored ##ignored mail@#ignored"
    #expect(DreamTag.detected(in: story) == ["città", "citta", "月_2", "αθήνα"])
    #expect(DreamTag.normalized("#\u{0300}") == nil)
    #expect(DreamTag.normalized("#" + String(repeating: "à", count: 49)) == nil)
    #expect(DreamTag.normalized("#a" + String(repeating: "\u{0301}", count: 50)) == nil)
}

@Test func tagEditsPreserveTheStoryAndControlExactTagSearch() throws {
    let story = "Dentro una #Casa e una #Casetta."
    var edits = DreamTagEdits()
    try edits.add("#Luna", in: story, limit: 3)
    try edits.remove("casa", in: story, limit: 3)
    let draft = DreamDraft(title: "Un sogno", body: story, tagEdits: edits)
    let summary = DreamEntry(id: UUID(), dream: draft, revision: 1).summary
    let locale = Locale(identifier: "it_IT")
    #expect(!summary.matches("#CASA", locale: locale))
    #expect(summary.matches("#casetta", locale: locale))
    #expect(summary.matches("#luna", locale: locale))
    #expect(summary.matches("casa", locale: locale))
    #expect(!summary.matches("#lun", locale: locale))
    try edits.add("#CASA", in: story, limit: 3)
    #expect(edits.tags(in: story) == ["casa", "casetta", "luna"])
    #expect(draft.body == story)
}

@Test func rejectsInvalidOrExcessiveTagEditsWithoutChangingTheDraft() throws {
    var edits = DreamTagEdits()
    try edits.add("luna", in: "#casa", limit: 1)
    try edits.add("LUNA", in: "#casa", limit: 1)
    #expect(throws: JournalError.tooManyTagEdits) { try edits.remove("casa", in: "#casa", limit: 1) }
    #expect(throws: JournalError.invalidTag) { try edits.add("due parole", in: "#casa", limit: 1) }
    #expect(edits.tags(in: "#casa") == ["casa", "luna"])
}
