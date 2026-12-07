import DreamAtlasCore
import Foundation
import Testing

@Test func localDaySurvivesMidnightAndTimeZoneChanges() throws {
    let instant = try Date("2024-02-29T23:30:00Z", strategy: .iso8601)
    let east = try #require(TimeZone(secondsFromGMT: 3600))
    let west = try #require(TimeZone(secondsFromGMT: -3600))
    let march = DreamDay.today(now: instant, timeZone: east)
    let february = DreamDay.today(now: instant, timeZone: west)
    #expect(DreamDay.isoDate(march) == "2024-03-01")
    #expect(DreamDay.isoDate(february) == "2024-02-29")
    #expect(DreamDay.formatted(february, locale: Locale(identifier: "it_IT")).contains("29"))
}

@Test func validatesTitleWithoutRewritingTheStory() throws {
    let draft = DreamDraft(title: "  La città \n", body: "  Testo inventato.\n\n")
    let validated = try draft.validated(limits: .defaults)
    #expect(validated.title == "La città")
    #expect(validated.body == draft.body)
    #expect(throws: JournalError.emptyTitle) { try DreamDraft(title: " \n").validated(limits: .defaults) }
}

@Test func enforcesConfiguredTitleAndUTF8Limits() throws {
    let data = Data(#"{"titleCharacters":1,"bodyBytes":2}"#.utf8)
    let limits = try JSONDecoder().decode(JournalLimits.self, from: data)
    #expect(try DreamDraft(title: "è", body: "é").validated(limits: limits).body == "é")
    #expect(throws: JournalError.titleTooLong) { try DreamDraft(title: "Due").validated(limits: limits) }
    #expect(throws: JournalError.bodyTooLong) { try DreamDraft(title: "A", body: "🌓").validated(limits: limits) }
}

@Test func findsTitleStoryAndDate() throws {
    let date = try Date("2026-03-24T00:00:00Z", strategy: .iso8601)
    let dream = DreamDraft(title: "La città azzurra", date: date, body: "Apparve un'àncora.")
    let entry = DreamEntry(id: UUID(), dream: dream, revision: 1).summary
    let locale = Locale(identifier: "it_IT")
    #expect(entry.matches(" CITTA ", locale: locale))
    #expect(entry.matches("ancora", locale: locale))
    #expect(entry.matches("2026-03-24", locale: locale))
    #expect(entry.matches("24/03/2026", locale: locale))
    #expect(!entry.matches("foresta", locale: locale))
}

@MainActor @Test func preservesUnsavedDraftAndRetriesAfterWriteFailure() throws {
    let store = ControlledStore()
    let journal = try JournalSession(store: store, limits: .defaults)
    journal.newDream()
    let draft = DreamDraft(title: "La casa inventata", body: "Un esempio sintetico.")
    journal.update(draft)
    store.failWrites = true
    journal.save()
    #expect(journal.issue == .saveFailed)
    #expect(journal.draft == draft)
    #expect(journal.hasUnsavedChanges)
    #expect(journal.entries.isEmpty)

    store.failWrites = false
    journal.save()
    #expect(journal.issue == nil)
    #expect(!journal.hasUnsavedChanges)
    #expect(!journal.isEditing)
    #expect(journal.entries.count == 1)

    journal.update(DreamDraft(title: "Ignorata"))
    #expect(journal.draft == draft)
    journal.beginEditing()
    #expect(journal.isEditing)
    journal.update(DreamDraft(title: "Bozza"))
    journal.cancelEditing()
    #expect(!journal.isEditing)
    #expect(journal.draft == draft)
}

@MainActor @Test func readsSavedDreamWithoutUsingOrChangingAnOpenDraft() throws {
    let store = ControlledStore()
    let journal = try JournalSession(store: store, limits: .defaults)
    journal.newDream()
    journal.update(DreamDraft(title: "Saved", body: "Saved story"))
    journal.save()
    let entry = try #require(journal.selectedEntry)
    journal.beginEditing()
    journal.update(DreamDraft(title: "Current draft", body: "Unsaved words"))
    let editorID = journal.editorID

    #expect(try journal.savedEntry(id: entry.id) == entry)
    #expect(journal.editorID == editorID)
    #expect(journal.isEditing && journal.hasUnsavedChanges)
    #expect(journal.draft?.body == "Unsaved words")
}

@MainActor
private final class ControlledStore: DreamStore {
    var failWrites = false
    private var saved: DreamEntry?

    func summaries() -> [DreamSummary] { [] }

    func entry(id: UUID) throws -> DreamEntry {
        guard let saved, saved.id == id else { throw JournalError.openFailed }
        return saved
    }

    func save(_ draft: DreamDraft, replacing entry: DreamEntry?) throws -> DreamEntry {
        guard !failWrites else { throw JournalError.saveFailed }
        let entry = DreamEntry(id: UUID(), dream: draft, revision: 1)
        saved = entry
        return entry
    }

    func delete(_ entry: DreamEntry) throws {}
}

@MainActor @Test func opensASuggestionAsADraftOnlyForItsSavedSource() throws {
    let store = ControlledStore()
    let journal = try JournalSession(store: store, limits: .defaults)
    journal.newDream()
    journal.update(DreamDraft(title: "Synthetic", body: "A blew door."))
    journal.save()
    let source = try #require(journal.selectedEntry)
    let suggestion = StoryDocument(runs: [.text("A blue door.", StoryStyle())])

    try journal.editSuggestedStory(suggestion, for: source)
    #expect(journal.isEditing && journal.hasUnsavedChanges)
    #expect(journal.draft?.body == "A blue door.")
    #expect(try store.entry(id: source.id) == source)
    #expect(throws: JournalError.entryChanged) { try journal.editSuggestedStory(suggestion, for: source) }
    journal.cancelEditing()
    journal.newDream()
    #expect(throws: JournalError.entryChanged) { try journal.editSuggestedStory(suggestion, for: source) }
}
