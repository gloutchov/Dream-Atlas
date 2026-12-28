import DreamAtlasAI
import DreamAtlasCore
import Foundation
import Observation

@MainActor @Observable
final class AutomaticDreamTags {
    enum Status: Equatable {
        case working, finished(updated: Int, failed: Int)
    }

    private let journal: JournalSession
    private let preferences: AutomaticTagPreferences
    private let local: LocalAIPreferences
    private let remote: RemoteAIPreferences
    private let makeClient: (JournalAssistantConnection) throws -> any DreamAIClient
    private var queue: [UUID: InterfaceLanguage] = [:]
    private var worker: Task<Void, Never>?
    private(set) var status: Status?

    init(journal: JournalSession, preferences: AutomaticTagPreferences, local: LocalAIPreferences,
         remote: RemoteAIPreferences, makeClient: ((JournalAssistantConnection) throws -> any DreamAIClient)? = nil) {
        self.journal = journal
        self.preferences = preferences
        self.local = local
        self.remote = remote
        self.makeClient = makeClient ?? { try $0.client(local: local, remote: remote) }
    }

    var connection: JournalAssistantConnection? {
        guard preferences.enabled else { return nil }
        return JournalAssistantConnection.selected(preferences.route, local: local, remote: remote)
    }

    var startupCandidates: [UUID] {
        guard connection != nil else { return [] }
        return journal.entries.filter(Self.needsTags).map(\.id)
    }

    func didSave(_ entry: DreamEntry, language: InterfaceLanguage) {
        if Self.needsTags(entry.summary) { enqueue([entry.id], language: language) }
    }

    func enqueue(_ ids: [UUID], language: InterfaceLanguage) {
        guard !ids.isEmpty, let connection else { return }
        for id in ids { queue[id] = language }
        guard worker == nil else { return }
        status = .working
        worker = Task { [weak self] in await self?.process(connection) }
    }

    func cancel() {
        worker?.cancel()
        worker = nil
        queue.removeAll()
        status = nil
    }

    private func process(_ expected: JournalAssistantConnection) async {
        var updated = 0
        var failed = 0
        while !Task.isCancelled, connection == expected, let (id, language) = queue.first {
            queue[id] = nil
            guard let summary = journal.entries.first(where: { $0.id == id }), Self.needsTags(summary) else { continue }
            do {
                let entry = try journal.savedEntry(id: id)
                guard Self.needsTags(entry.summary) else { continue }
                let client = try makeClient(expected)
                let tags = try await DreamTagSuggestion.generate(for: entry.dream.story, language: language,
                                                                 model: expected.model, client: client)
                try Task.checkCancellation()
                guard connection == expected else { break }
                if try journal.applyAutomaticTags(tags, to: entry) { updated += 1 }
            } catch is CancellationError {
                break
            } catch {
                failed += 1
            }
        }
        guard !Task.isCancelled else { return }
        worker = nil
        queue.removeAll()
        status = connection == expected ? .finished(updated: updated, failed: failed) : nil
    }

    private static func needsTags(_ entry: DreamSummary) -> Bool {
        !entry.isArchived && entry.tags.isEmpty && entry.body.contains { !$0.isWhitespace }
    }
}
