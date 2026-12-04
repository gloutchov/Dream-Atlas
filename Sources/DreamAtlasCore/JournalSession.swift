import Foundation
import Observation

public enum JournalError: Error, Equatable {
    case emptyTitle, titleTooLong, bodyTooLong, archiveUnavailable, archiveInUse, saveFailed, deleteFailed, entryChanged
}

@MainActor
public protocol DreamStore {
    func entries() throws -> [DreamEntry]
    func save(_ draft: DreamDraft, replacing entry: DreamEntry?) throws -> DreamEntry
    func delete(_ entry: DreamEntry) throws
}

@MainActor @Observable
public final class JournalSession {
    public private(set) var entries: [DreamEntry]
    public private(set) var selectedEntry: DreamEntry?
    public private(set) var draft: DreamDraft?
    public private(set) var issue: JournalError?
    public let limits: JournalLimits

    private let store: any DreamStore
    private var originalDraft: DreamDraft?

    public init(store: any DreamStore, limits: JournalLimits) throws {
        self.store = store
        self.limits = limits
        entries = try store.entries().sorted(by: Self.newestFirst)
    }

    public var hasUnsavedChanges: Bool { draft != originalDraft }

    public func open(_ id: UUID) {
        guard let entry = entries.first(where: { $0.id == id }) else { return }
        edit(entry.dream, selectedEntry: entry)
    }

    public func newDream() {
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
            entries.append(saved)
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

    private nonisolated static func newestFirst(_ lhs: DreamEntry, _ rhs: DreamEntry) -> Bool {
        if lhs.dream.date != rhs.dream.date { return lhs.dream.date > rhs.dream.date }
        return lhs.id.uuidString < rhs.id.uuidString
    }
}
