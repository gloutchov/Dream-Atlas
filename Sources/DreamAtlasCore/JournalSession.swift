import Foundation
import Observation

public enum JournalError: Error, Equatable {
    case emptyTitle, titleTooLong, bodyTooLong, archiveUnavailable, archiveInUse, saveFailed, deleteFailed, entryChanged
    case openFailed, invalidTag, tooManyTagEdits, imageUnreadable, invalidImage, imageTooLarge, tooManyImages, captionTooLong
}

@MainActor
public protocol DreamStore {
    func summaries() throws -> [DreamSummary]
    func entry(id: UUID) throws -> DreamEntry
    func save(_ draft: DreamDraft, replacing entry: DreamEntry?) throws -> DreamEntry
    func delete(_ entry: DreamEntry) throws
}

@MainActor @Observable
public final class JournalSession {
    public private(set) var entries: [DreamSummary]
    public private(set) var selectedEntry: DreamEntry?
    public private(set) var draft: DreamDraft?
    public private(set) var issue: JournalError?
    public private(set) var editorID = UUID()
    public let limits: JournalLimits

    private let store: any DreamStore
    private var originalDraft: DreamDraft?

    public init(store: any DreamStore, limits: JournalLimits) throws {
        self.store = store
        self.limits = limits
        entries = try store.summaries().sorted(by: Self.newestFirst)
    }

    public var hasUnsavedChanges: Bool { draft != originalDraft }

    public func open(_ id: UUID) {
        do {
            let entry = try store.entry(id: id)
            editorID = UUID()
            edit(entry.dream, selectedEntry: entry)
        } catch {
            issue = (error as? JournalError) ?? .openFailed
        }
    }

    public func newDream() {
        editorID = UUID()
        edit(DreamDraft(), selectedEntry: nil)
    }

    public func update(_ draft: DreamDraft) {
        self.draft = draft
        issue = nil
    }

    public func save() {
        guard let draft else { return }
        do {
            let saved = try store.save(draft, replacing: selectedEntry)
            entries.removeAll { $0.id == saved.id }
            entries.append(saved.summary)
            entries.sort(by: Self.newestFirst)
            edit(saved.dream, selectedEntry: saved)
        } catch {
            issue = (error as? JournalError) ?? .saveFailed
        }
    }

    public func deleteSelected() {
        guard let entry = selectedEntry else { return }
        do {
            try store.delete(entry)
            entries.removeAll { $0.id == entry.id }
            editorID = UUID()
            edit(nil, selectedEntry: nil)
        } catch {
            issue = (error as? JournalError) ?? .deleteFailed
        }
    }

    private func edit(_ draft: DreamDraft?, selectedEntry: DreamEntry?) {
        self.draft = draft
        originalDraft = draft
        self.selectedEntry = selectedEntry
        issue = nil
    }

    private nonisolated static func newestFirst(_ lhs: DreamSummary, _ rhs: DreamSummary) -> Bool {
        if lhs.date != rhs.date { return lhs.date > rhs.date }
        return lhs.id.uuidString < rhs.id.uuidString
    }
}
