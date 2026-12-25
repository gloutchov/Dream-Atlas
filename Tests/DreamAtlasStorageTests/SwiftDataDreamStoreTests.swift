import DreamAtlasCore
@testable import DreamAtlasStorage
import Foundation
import SwiftData
import Testing

@MainActor @Test func createsChangesReopensAndDeletesAStoredDream() throws {
    try withTemporaryDirectory { directory in
        let dream = DreamDraft(title: "La luna di carta", body: "Racconto inventato.\n\n")
        let changed = DreamDraft(title: "La città di carta", date: dream.date, body: dream.body)
        let saved: DreamEntry
        do {
            let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
            #expect(try store.summaries().isEmpty)
            let original = try store.save(dream, replacing: nil)
            saved = try store.save(changed, replacing: original)
            #expect(saved.id == original.id)
            #expect(saved.revision == original.revision + 1)
            #expect(throws: JournalError.entryChanged) { try store.save(dream, replacing: original) }
            #expect(throws: JournalError.entryChanged) { try store.delete(original) }
        }
        do {
            let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
            #expect(try store.summaries().map(\.id) == [saved.id])
            #expect(try store.entry(id: saved.id) == saved)
            #expect(saved.dream == changed)
            try store.delete(saved)
        }
        let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
        #expect(try store.summaries().isEmpty)
    }
}

@MainActor @Test func rejectsSecondWriterAndUsesPrivateArchivePermissions() throws {
    try withTemporaryDirectory { directory in
        let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
        #expect(throws: JournalError.archiveInUse) {
            try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
        }
        let archive = directory.appendingPathComponent("Dream Atlas")
        let attributes = try FileManager.default.attributesOfItem(atPath: archive.path)
        #expect((attributes[.posixPermissions] as? NSNumber)?.intValue == 0o700)
        #expect(try store.summaries().isEmpty)
    }
}

@MainActor @Test func rejectsSymbolicDatabaseAndSidecarPaths() throws {
    for suffix in ["", "-wal", "-shm"] {
        try withTemporaryDirectory { directory in
            let archive = directory.appendingPathComponent("Dream Atlas")
            try FileManager.default.createDirectory(at: archive, withIntermediateDirectories: false,
                                                    attributes: [.posixPermissions: 0o700])
            let outside = directory.appendingPathComponent("outside")
            let contents = Data("untouched".utf8)
            try contents.write(to: outside)
            let link = archive.appendingPathComponent("journal.store" + suffix)
            try FileManager.default.createSymbolicLink(at: link, withDestinationURL: outside)
            #expect(throws: JournalError.archiveUnavailable) {
                try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
            }
            #expect(try Data(contentsOf: outside) == contents)
        }
    }
}

@MainActor @Test func rejectsInvalidEditWithoutLosingStoredEntry() throws {
    try withTemporaryDirectory { directory in
        let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
        let saved = try store.save(DreamDraft(title: "Un’isola"), replacing: nil)
        #expect(throws: JournalError.emptyTitle) { try store.save(DreamDraft(), replacing: saved) }
        #expect(try store.entry(id: saved.id) == saved)
    }
}

@MainActor @Test func upgradesAnUnmodifiedV1Archive() throws {
    try withTemporaryDirectory { directory in
        let legacy: DreamEntry
        do {
            let archive = try JournalArchive(applicationSupport: directory)
            let schema = Schema(versionedSchema: JournalSchemaV1.self)
            let configuration = ModelConfiguration(schema: schema, url: archive.database, cloudKitDatabase: .none)
            let container = try ModelContainer(for: schema, configurations: [configuration])
            let record = JournalSchemaV1.Record(dream: DreamDraft(title: "C1", body: "Una #Città di carta"))
            record.update(from: DreamDraft(title: "C1 · seconda revisione", date: record.day, body: record.body))
            container.mainContext.insert(record)
            try container.mainContext.save()
            legacy = record.entry
        }
        let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
        #expect(try store.entry(id: legacy.id) == legacy)
        let summary = try #require(store.summaries().first)
        #expect(summary.matches("#città", locale: Locale(identifier: "it_IT")))
        var changed = legacy.dream
        changed.images = [try sampleImage(in: directory)]
        #expect(try store.save(changed, replacing: legacy).revision == legacy.revision + 1)
    }
}

@MainActor @Test func reopensImagesCaptionsAndTagEditsAndRemovesDeletedAttachments() throws {
    try withTemporaryDirectory { directory in
        var draft = DreamDraft(title: "L’isola", body: "Vicino a #Casa.")
        var firstImage = try sampleImage(in: directory)
        firstImage.caption = "Una didascalia"
        let secondImage = try sampleImage(in: directory)
        draft.images = [firstImage, secondImage]
        try draft.tagEdits.add("mare", in: draft.body, limit: 128)
        try draft.tagEdits.remove("casa", in: draft.body, limit: 128)
        let saved: DreamEntry
        do {
            let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
            saved = try store.save(draft, replacing: nil)
        }
        let revised: DreamEntry
        do {
            let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
            #expect(try store.entry(id: saved.id) == saved)
            let summary = try #require(store.summaries().first)
            #expect(summary.matches("#mare", locale: Locale(identifier: "it_IT")))
            #expect(!summary.matches("#casa", locale: Locale(identifier: "it_IT")))
            draft.images.removeLast()
            draft.images[0].caption = "Modificata"
            revised = try store.save(draft, replacing: saved)
            #expect(revised.dream.images.first?.data == firstImage.data)
        }
        #expect(try attachmentCount(in: directory) == 1)
        do {
            let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
            #expect(try store.entry(id: saved.id) == revised)
            try store.delete(revised)
        }
        #expect(try attachmentCount(in: directory) == 0)
    }
}

@MainActor
private func attachmentCount(in directory: URL) throws -> Int {
    let database = directory.appendingPathComponent("Dream Atlas/journal.store")
    let schema = Schema(versionedSchema: JournalSchemaV5.self)
    let configuration = ModelConfiguration(schema: schema, url: database, allowsSave: false, cloudKitDatabase: .none)
    let container = try ModelContainer(for: schema, configurations: [configuration])
    return try container.mainContext.fetchCount(FetchDescriptor<JournalSchemaV5.Attachment>())
}

@MainActor @Test func graphReflectsOnlyCommittedTagChangesAndDreamRemoval() throws {
    try withTemporaryDirectory { directory in
        let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
        let origin = try store.save(DreamDraft(title: "La casa", body: "#casa #luna"), replacing: nil)
        let linked = try store.save(DreamDraft(title: "Il mare", body: "#casa"), replacing: nil)
        _ = try store.save(DreamDraft(title: "La luna", body: "#luna"), replacing: nil)
        let journal = try JournalSession(store: store, limits: .defaults)
        journal.open(linked.id)
        journal.beginEditing()
        var draft = try #require(journal.draft)
        try draft.tagEdits.remove("casa", in: draft.body, limit: journal.limits.tagEditsPerDream)
        journal.update(draft)

        let beforeSave = CorrelationGraph(entries: journal.entries)
        #expect(beforeSave.neighborhood(of: origin.id)?.sharedTags.map(\.name) == ["casa", "luna"])
        journal.save()
        #expect(journal.issue == nil)
        let afterSave = CorrelationGraph(entries: journal.entries)
        #expect(afterSave.neighborhood(of: origin.id, preferredTag: "casa")?.activeTag?.name == "luna")
        #expect(afterSave.neighborhood(of: linked.id)?.sharedTags.isEmpty == true)

        journal.open(origin.id)
        journal.deleteSelected()
        let afterDelete = CorrelationGraph(entries: journal.entries)
        #expect(afterDelete.neighborhood(of: origin.id) == nil)
        #expect(afterDelete.neighborhood(of: linked.id)?.sharedTags.isEmpty == true)
    }
}

@MainActor @Test func migratesV2WithoutLosingImagesAndReopensRichText() throws {
    try withTemporaryDirectory { directory in
        var image = try sampleImage(in: directory)
        image.caption = "Una didascalia"
        let legacy = DreamDraft(title: "La casa", body: "Dentro una #casa.\n\n", images: [image])
        let id: UUID
        do {
            let archive = try JournalArchive(applicationSupport: directory)
            let schema = Schema(versionedSchema: JournalSchemaV2.self)
            let configuration = ModelConfiguration(schema: schema, url: archive.database, cloudKitDatabase: .none)
            let container = try ModelContainer(for: schema, configurations: [configuration])
            let context = ModelContext(container)
            let record = JournalSchemaV2.Record(dream: legacy)
            context.insert(record)
            try record.apply(legacy, context: context)
            try context.save()
            id = record.id
        }
        let updated: DreamEntry
        do {
            let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
            let migrated = try store.entry(id: id)
            #expect(migrated.dream == legacy)
            #expect(migrated.dream.story.runs.last == .image(image.id))
            #expect(migrated.dream.story.placement(of: image.id) == .block)
            var style = StoryStyle()
            style.quote = true
            style.alignment = .center
            var draft = migrated.dream
            draft.richStory = StoryDocument(runs: [
                .text("In una #casa.\n", style), .image(image.id),
                .text("\nPoi mi svegliai.", StoryStyle()), .note(StoryNote(text: "Una nota"))
            ], imagePlacements: [image.id: .right])
            updated = try store.save(draft, replacing: migrated)
            #expect(updated.dream.body == "In una #casa.\n\nPoi mi svegliai.")
            #expect(updated.dream.images == [image])
            let summaries = try store.summaries()
            #expect(summaries.first?.tags == ["casa"])
        }
        let reopened = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
        let restored = try reopened.entry(id: id)
        #expect(restored == updated)
        #expect(restored.dream.story.placement(of: image.id) == .right)
    }
}

@MainActor @Test func migratesV3AndKeepsInterpretationHistorySeparateFromDreams() throws {
    try withTemporaryDirectory { directory in
        let legacy: DreamEntry
        do {
            let archive = try JournalArchive(applicationSupport: directory)
            let schema = Schema(versionedSchema: JournalSchemaV3.self)
            let configuration = ModelConfiguration(schema: schema, url: archive.database, cloudKitDatabase: .none)
            let container = try ModelContainer(for: schema, configurations: [configuration])
            let record = JournalSchemaV3.Record(dream: DreamDraft(title: "Migration sample", body: "A #bridge."))
            container.mainContext.insert(record)
            try container.mainContext.save()
            legacy = try record.entry()
        }
        let first = try #require(InterpretationContent(text: "A tentative interpretation", tags: ["#Change", "change"]))
        let second = try #require(InterpretationContent(text: "Another reading with #incidental", tags: ["change"]))
        let otherID: UUID
        do {
            let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
            let journal = try JournalSession(store: store, limits: .defaults)
            #expect(journal.interpretations.isEmpty)
            journal.open(legacy.id)
            let original = try #require(journal.selectedEntry)
            #expect(original == legacy)
            let saved = try journal.saveInterpretation(first, for: original)
            #expect(saved.content.tags == ["change"])
            #expect(try store.entry(id: legacy.id) == original)
            #expect(journal.entries.first?.tags == ["bridge"])

            var edited = original.dream
            edited.body = "An edited #bridge."
            let revised = try store.save(edited, replacing: original)
            #expect(throws: JournalError.entryChanged) { try store.saveInterpretation(second, for: original) }
            let regenerated = try store.saveInterpretation(second, for: revised)
            #expect(saved.id != regenerated.id)
            #expect(regenerated.graphNode(title: edited.title).tags == ["change"])
            let other = try store.save(DreamDraft(title: "Separate dream"), replacing: nil)
            _ = try store.saveInterpretation(first, for: other)
            otherID = other.id
        }
        do {
            let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
            let journal = try JournalSession(store: store, limits: .defaults)
            #expect(journal.interpretations.filter { $0.dreamID == legacy.id }.count == 2)
            let title = journal.entries.first(where: { $0.id == legacy.id })?.title ?? ""
            let graph = CorrelationGraph(entries: journal.interpretations.map { $0.graphNode(title: title) })
            let selected = try #require(journal.interpretations.first)
            #expect(graph.neighborhood(of: selected.id)?.relatedDreams.count == 2)
            journal.open(legacy.id)
            journal.deleteSelected()
            #expect(journal.interpretations.map(\.dreamID) == [otherID])
        }
        let reopened = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
        #expect(try reopened.interpretations().map(\.dreamID) == [otherID])
    }
}

@MainActor @Test func migratesV4DreamsAndInterpretationsAsActive() throws {
    try withTemporaryDirectory { directory in
        let legacy: DreamEntry
        let interpretation: DreamInterpretation
        do {
            let archive = try JournalArchive(applicationSupport: directory)
            let schema = Schema(versionedSchema: JournalSchemaV4.self)
            let configuration = ModelConfiguration(schema: schema, url: archive.database, cloudKitDatabase: .none)
            let container = try ModelContainer(for: schema, configurations: [configuration])
            let context = ModelContext(container)
            var image = try sampleImage(in: directory)
            image.caption = "A bridge"
            let story = StoryDocument(runs: [.text("Across a #bridge.", StoryStyle()), .image(image.id)])
            let draft = DreamDraft(title: "Migration sample", body: story.plainText, images: [image], richStory: story)
            let record = JournalSchemaV3.Record(dream: draft)
            record.revision = 2
            context.insert(record)
            try record.apply(draft, context: context, limits: JournalLimits.defaults.story)
            legacy = try record.entry()
            let content = try #require(InterpretationContent(text: "A possible reading", tags: ["change"]))
            interpretation = DreamInterpretation(dreamID: record.id, content: content)
            context.insert(try JournalSchemaV4.Interpretation(interpretation))
            try context.save()
        }

        let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
        let journal = try JournalSession(store: store, limits: .defaults)
        #expect(try store.entry(id: legacy.id) == legacy)
        #expect(journal.dreams(archived: false).map(\.id) == [legacy.id])
        #expect(journal.dreams(archived: true).isEmpty)
        #expect(journal.interpretations == [interpretation])
        #expect(!journal.interpretationLoadFailed)
    }
}

@MainActor @Test func archivesRestoresAndDeletesDreamsAndInterpretationsIndependently() throws {
    try withTemporaryDirectory { directory in
        let dreamID: UUID
        let archivedReadingID: UUID
        let activeReadingID: UUID
        let content = try #require(InterpretationContent(text: "One reading", tags: ["change"]))
        do {
            let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
            let dream = try store.save(DreamDraft(title: "Paper bridge", body: "A #bridge."), replacing: nil)
            dreamID = dream.id
            let journal = try JournalSession(store: store, limits: .defaults)
            journal.open(dreamID)
            let first = try journal.saveInterpretation(content, for: dream)
            let second = try journal.saveInterpretation(content, for: dream)
            archivedReadingID = first.id
            activeReadingID = second.id
            journal.setSelectedDreamArchived(true)
            #expect(journal.issue == nil)
            #expect(journal.selectedEntry == nil)
            #expect(journal.dreams(archived: false).isEmpty)
            #expect(journal.dreams(archived: true).first?.matches("#bridge", locale: .current) == true)
            #expect(journal.interpretations.allSatisfy { !$0.isArchived })
            #expect(throws: JournalError.entryChanged) { try store.delete(dream) }
            try journal.setInterpretationArchived(true, interpretation: first)
            #expect(journal.interpretations.filter(\.isArchived).map(\.id) == [first.id])
        }

        do {
            let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
            let journal = try JournalSession(store: store, limits: .defaults)
            journal.open(dreamID)
            let archived = try #require(journal.selectedEntry)
            #expect(archived.isArchived)
            #expect(archived.revision == 2)
            #expect(journal.dreams(archived: true).map(\.id) == [dreamID])
            let storedReading = try #require(journal.interpretations.first { $0.id == archivedReadingID })
            #expect(storedReading.isArchived)
            #expect(storedReading.content == content)
            try journal.setInterpretationArchived(false, interpretation: storedReading)
            #expect(journal.interpretations.allSatisfy { !$0.isArchived })
            #expect(throws: JournalError.deleteInterpretationFailed) { try store.deleteInterpretation(storedReading) }
            try journal.setInterpretationArchived(true, interpretation: #require(journal.interpretations.first { $0.id == archivedReadingID }))
            try journal.deleteInterpretation(#require(journal.interpretations.first { $0.id == archivedReadingID }))
            #expect(journal.interpretations.map(\.id) == [activeReadingID])
            #expect(try store.entry(id: dreamID) == archived)
            journal.setSelectedDreamArchived(false)
            #expect(journal.dreams(archived: false).map(\.id) == [dreamID])
            journal.open(dreamID)
            #expect(journal.selectedEntry?.revision == 3)
            let sibling = try #require(journal.interpretations.first)
            try journal.setInterpretationArchived(true, interpretation: sibling)
            journal.setSelectedDreamArchived(true)
            journal.open(dreamID)
            journal.deleteSelected()
            #expect(journal.entries.isEmpty)
            #expect(journal.interpretations.isEmpty)
        }
        let reopened = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
        #expect(try reopened.summaries().isEmpty)
        #expect(try reopened.interpretations().isEmpty)
    }
}

private func sampleImage(in directory: URL) throws -> DreamImage {
    let png = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNwaPgPAALDAcBv0mA2AAAAAElFTkSuQmCC"
    let fixture = try #require(Data(base64Encoded: png))
    let url = directory.appendingPathComponent("fixture.png")
    try fixture.write(to: url)
    return try DreamImageImporter.load(from: url, limits: .defaults)
}

private func withTemporaryDirectory(_ body: (URL) throws -> Void) throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: directory) }
    try body(directory)
}

@MainActor @Test func appendsAnIllustrationWithoutChangingExistingStoryContentAndReopensIt() throws {
    try withTemporaryDirectory { directory in
        let originalID: UUID
        let first = try sampleImage(in: directory)
        var illustration = try sampleImage(in: directory)
        illustration.caption = "Paper moon"
        let note = StoryNote(text: "Synthetic note")
        let story = StoryDocument(runs: [.text("Dream text", StoryStyle()), .image(first.id), .note(note)],
                                  imagePlacements: [first.id: .right])
        do {
            let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
            let source = try store.save(DreamDraft(title: "Synthetic", images: [first], richStory: story), replacing: nil)
            originalID = source.id
            let journal = try JournalSession(store: store, limits: .defaults)
            journal.open(source.id)
            journal.beginEditing()
            #expect(throws: JournalError.entryChanged) { try journal.appendImage(illustration, to: source) }
            journal.cancelEditing()
            try journal.appendImage(illustration, to: source)
            #expect(journal.selectedEntry?.revision == source.revision + 1)
            #expect(throws: JournalError.entryChanged) { try journal.appendImage(illustration, to: source) }
        }
        let reopened = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
        let saved = try reopened.entry(id: originalID)
        #expect(saved.dream.images == [first, illustration])
        #expect(saved.dream.story.runs == story.runs + [.image(illustration.id)])
        #expect(saved.dream.story.placement(of: first.id) == .right)
        #expect(saved.dream.body == story.plainText)
    }
}
