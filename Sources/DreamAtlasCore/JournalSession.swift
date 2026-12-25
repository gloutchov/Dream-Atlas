import Foundation
import Observation

public enum JournalError: Error, Equatable {
    case emptyTitle, titleTooLong, bodyTooLong, archiveUnavailable, archiveInUse, saveFailed, deleteFailed, entryChanged
    case openFailed, invalidTag, tooManyTagEdits, imageUnreadable, invalidImage, imageTooLarge, tooManyImages, captionTooLong
    case invalidStory, storyTooLarge, invalidLink, invalidNote, tooManyNotes, exportFailed
    case archiveChangeFailed, deleteInterpretationFailed
}

@MainActor
public protocol DreamStore {
    func summaries() throws -> [DreamSummary]
    func entry(id: UUID) throws -> DreamEntry
    func save(_ draft: DreamDraft, replacing entry: DreamEntry?) throws -> DreamEntry
    func delete(_ entry: DreamEntry) throws
}

@MainActor
package protocol DreamArchivingStore: DreamStore {
    func setArchived(_ archived: Bool, for entry: DreamEntry) throws -> DreamEntry
}

@MainActor @Observable
public final class JournalSession {
    public private(set) var entries: [DreamSummary]
    package private(set) var interpretations: [DreamInterpretation]
    package private(set) var assistantRevision = UUID()
    package private(set) var interpretationLoadFailed = false
    public private(set) var selectedEntry: DreamEntry?
    public private(set) var draft: DreamDraft?
    public private(set) var issue: JournalError?
    public private(set) var editorID = UUID()
    public private(set) var isEditing = false
    public let limits: JournalLimits

    private let store: any DreamStore
    private var originalDraft: DreamDraft?

    public init(store: any DreamStore, limits: JournalLimits) throws {
        self.store = store
        self.limits = limits
        entries = try store.summaries().sorted(by: Self.newestFirst)
        do {
            interpretations = try (store as? any DreamInterpretationStore)?.interpretations() ?? []
        } catch {
            interpretations = []
            interpretationLoadFailed = true
        }
    }

    public var hasUnsavedChanges: Bool { draft != originalDraft }

    package func savedEntry(id: UUID) throws -> DreamEntry {
        try store.entry(id: id)
    }

    package func imageAttachmentSource(id: UUID, revision: Int? = nil) throws -> DreamEntry {
        let entry = try store.entry(id: id)
        guard !entry.isArchived, revision == nil || entry.revision == revision,
              !(isEditing && selectedEntry?.id == id) else { throw JournalError.entryChanged }
        guard entry.dream.images.count < limits.images.count else { throw JournalError.tooManyImages }
        return entry
    }

    package func appendImage(_ image: DreamImage, to source: DreamEntry) throws {
        let entry = try imageAttachmentSource(id: source.id, revision: source.revision)
        var dream = entry.dream
        let story = dream.story
        dream.images.append(image)
        dream.richStory = story.replacingRuns(story.runs + [.image(image.id)])
        let saved = try store.save(dream, replacing: entry)
        updateSummary(saved)
        if selectedEntry?.id == saved.id {
            editorID = UUID()
            display(saved, editing: false)
        }
    }

    package func dreams(archived: Bool) -> [DreamSummary] {
        entries.filter { $0.isArchived == archived }
    }

    package func setSelectedDreamArchived(_ archived: Bool) {
        guard !isEditing, let entry = selectedEntry, let store = store as? any DreamArchivingStore else { return }
        do {
            let saved = try store.setArchived(archived, for: entry)
            updateSummary(saved)
            clearSelection()
        } catch {
            issue = (error as? JournalError) ?? .archiveChangeFailed
        }
    }

    package func clearSelection() {
        editorID = UUID()
        display(nil, editing: false)
    }

    public func open(_ id: UUID) {
        do {
            let entry = try store.entry(id: id)
            editorID = UUID()
            display(entry, editing: false)
        } catch {
            issue = (error as? JournalError) ?? .openFailed
        }
    }

    public func newDream() {
        editorID = UUID()
        display(nil, editing: true)
    }

    public func beginEditing() {
        guard let selectedEntry, !isEditing else { return }
        editorID = UUID()
        display(selectedEntry, editing: true)
    }

    package func editSuggestedStory(_ story: StoryDocument, for source: DreamEntry) throws {
        guard let entry = selectedEntry, !isEditing, entry.id == source.id, entry.revision == source.revision,
              try store.entry(id: entry.id).revision == source.revision else { throw JournalError.entryChanged }
        var candidate = entry.dream
        candidate.richStory = story
        candidate = try candidate.validated(limits: limits)
        _ = try story.encoded(limits: limits.story)
        beginEditing()
        update(candidate)
    }

    package func saveInterpretation(_ content: InterpretationContent, for source: DreamEntry) throws -> DreamInterpretation {
        guard !isEditing, selectedEntry?.id == source.id, selectedEntry?.revision == source.revision else {
            throw JournalError.entryChanged
        }
        guard !interpretationLoadFailed, let store = store as? any DreamInterpretationStore else {
            throw JournalError.saveFailed
        }
        let saved = try store.saveInterpretation(content, for: source)
        interpretations.insert(saved, at: 0)
        assistantRevision = UUID()
        return saved
    }

    package func setInterpretationArchived(_ archived: Bool, interpretation: DreamInterpretation) throws {
        guard let index = interpretations.firstIndex(of: interpretation),
              let store = store as? any DreamInterpretationStore else { throw JournalError.archiveChangeFailed }
        interpretations[index] = try store.setArchived(archived, for: interpretation)
        assistantRevision = UUID()
    }

    package func deleteInterpretation(_ interpretation: DreamInterpretation) throws {
        guard let index = interpretations.firstIndex(of: interpretation),
              let store = store as? any DreamInterpretationStore else { throw JournalError.deleteInterpretationFailed }
        try store.deleteInterpretation(interpretation)
        interpretations.remove(at: index)
        assistantRevision = UUID()
    }

    package func applySuggestedTags(_ tags: [String], to source: DreamEntry) throws {
        guard !isEditing else { throw JournalError.entryChanged }
        let current = try store.entry(id: source.id)
        guard current.revision == source.revision else { throw JournalError.entryChanged }
        var candidate = current.dream
        for tag in tags {
            try candidate.tagEdits.add(tag, in: candidate.body, limit: limits.tagEditsPerDream)
        }
        guard candidate != current.dream else { return }
        let saved = try store.save(candidate, replacing: current)
        updateSummary(saved)
        if selectedEntry?.id == saved.id { display(saved, editing: false) }
    }

    public func cancelEditing() {
        guard isEditing else { return }
        editorID = UUID()
        display(selectedEntry, editing: false)
    }

    public func update(_ draft: DreamDraft) {
        guard isEditing else { return }
        self.draft = draft
        issue = nil
    }

    public func save() {
        guard isEditing, let draft else { return }
        do {
            let saved = try store.save(draft, replacing: selectedEntry)
            updateSummary(saved)
            editorID = UUID()
            display(saved, editing: false)
        } catch {
            issue = (error as? JournalError) ?? .saveFailed
        }
    }

    public func deleteSelected() {
        guard let entry = selectedEntry else { return }
        do {
            try store.delete(entry)
            entries.removeAll { $0.id == entry.id }
            interpretations.removeAll { $0.dreamID == entry.id }
            assistantRevision = UUID()
            clearSelection()
        } catch {
            issue = (error as? JournalError) ?? .deleteFailed
        }
    }

    private func updateSummary(_ entry: DreamEntry) {
        entries.removeAll { $0.id == entry.id }
        entries.append(entry.summary)
        entries.sort(by: Self.newestFirst)
        assistantRevision = UUID()
    }

    private func display(_ entry: DreamEntry?, editing: Bool) {
        draft = entry?.dream ?? (editing ? DreamDraft() : nil)
        originalDraft = draft
        selectedEntry = entry
        isEditing = editing
        issue = nil
    }

    private nonisolated static func newestFirst(_ lhs: DreamSummary, _ rhs: DreamSummary) -> Bool {
        if lhs.date != rhs.date { return lhs.date > rhs.date }
        return lhs.id.uuidString < rhs.id.uuidString
    }
}
