import DreamAtlasAI
import DreamAtlasCore
import DreamAtlasWiki
import Foundation
import Observation

@MainActor @Observable
final class JournalAssistantWorkspace {
    enum Operation { case chat(String), wiki(UUID) }
    typealias ClientFactory = @MainActor (JournalAssistantConnection) throws -> any DreamAIClient

    struct Transfer: Identifiable {
        let id = UUID()
        let scope: ConversationScope
        let revision: UUID
        let connection: JournalAssistantConnection
        let request: JournalAssistant.Request
    }

    private struct Thread {
        var turns: [JournalChatTurn] = []
    }

    let journal: JournalSession
    private let limits: AssistantLimits
    private let assistant: JournalAssistant
    private let wiki: JournalWikiStore
    private var threads: [ConversationScope: Thread] = [:]
    private var recentScopes: [ConversationScope] = []
    private var observedRevision: UUID
    private(set) var notes: [WikiNote] = []
    private(set) var wikiLoading = true
    private(set) var wikiUnavailable = false
    private(set) var problem: (any Error)?
    private(set) var pending: Transfer?
    private(set) var latestTurn: JournalChatTurn?
    private(set) var busy = false
    private var workID: UUID?
    @ObservationIgnored private var work: Task<Void, Never>?

    init(journal: JournalSession, wikiFolder: URL, limits: AssistantLimits) {
        self.journal = journal
        self.limits = limits
        observedRevision = journal.assistantRevision
        assistant = JournalAssistant(limits: limits)
        wiki = JournalWikiStore(folder: wikiFolder, limits: limits)
    }

    func turns(in scope: ConversationScope) -> [JournalChatTurn] { threads[scope]?.turns ?? [] }

    func clear(_ scope: ConversationScope) {
        cancel()
        threads[scope] = nil
        recentScopes.removeAll { $0 == scope }
    }

    func cancel() {
        work?.cancel()
        work = nil
        workID = nil
        busy = false
        pending = nil
    }

    func dismissTransfer() { pending = nil }

    func refreshWiki(language: InterfaceLanguage) async {
        let revision = journal.assistantRevision
        if observedRevision != revision {
            observedRevision = revision
            cancel()
            threads.removeAll()
            recentScopes.removeAll()
            problem = nil
            latestTurn = nil
            notes.removeAll()
        }
        wikiLoading = true
        defer { if journal.assistantRevision == revision { wikiLoading = false } }
        guard !journal.interpretationLoadFailed else {
            wikiUnavailable = true
            notes.removeAll()
            return
        }
        do {
            let current = try await wiki.current(in: currentCorpus, language: language)
            guard !Task.isCancelled, journal.assistantRevision == revision else { return }
            notes = current
            wikiUnavailable = false
        } catch {
            guard !Task.isCancelled, journal.assistantRevision == revision else { return }
            wikiUnavailable = true
            notes.removeAll()
        }
    }

    func begin(_ operation: Operation, scope: ConversationScope, connection: JournalAssistantConnection,
               includeWiki: Bool, language: InterfaceLanguage, client: @escaping ClientFactory) {
        guard !busy, pending == nil else { return }
        let revision = journal.assistantRevision
        let corpus = currentCorpus
        let history = turns(in: scope)
        let candidates = includeWiki && !wikiUnavailable && !wikiLoading ? notes : []
        start { [weak self] in
            guard let self else { return }
            let request: JournalAssistant.Request
            switch operation {
            case let .chat(question):
                request = try await assistant.prepareChat(question: question, scope: scope, corpus: corpus,
                                                          wiki: candidates, history: history, includeWiki: includeWiki,
                                                          model: connection.limits, language: language)
            case let .wiki(dream):
                guard !wikiUnavailable, !wikiLoading, !journal.interpretationLoadFailed else { throw WikiError.unavailable }
                request = try await assistant.prepareWiki(dream: dream, corpus: corpus, model: connection.limits,
                                                          language: language)
            }
            try Task.checkCancellation()
            guard journal.assistantRevision == revision else { throw WikiError.staleSources }
            let transfer = Transfer(scope: scope, revision: revision, connection: connection, request: request)
            if connection.route == .remote, scope == .journal || request.includesWiki || operation.analyzesWiki {
                pending = transfer
            } else {
                try await generate(transfer, language: language, client: client)
            }
        }
    }

    @discardableResult
    func authorize(_ transfer: Transfer, allowWiki: Bool, language: InterfaceLanguage,
                   client: @escaping ClientFactory) -> Bool {
        guard !busy, pending?.id == transfer.id, transfer.connection.route == .remote,
              !transfer.request.includesWiki || allowWiki else { return false }
        pending = nil
        start { [weak self] in
            try await self?.generate(transfer, language: language, client: client)
        }
        return true
    }

    func apply(_ selection: Set<String>, from note: WikiNote) throws {
        let corpus = currentCorpus
        guard notes.contains(note), !selection.isEmpty, selection.isSubset(of: Set(note.tags)),
              note.sources.allSatisfy(corpus.containsCurrent) else { throw WikiError.staleSources }
        let entry = try journal.savedEntry(id: note.id)
        try journal.applySuggestedTags(selection.sorted(), to: entry)
    }

    private var currentCorpus: JournalCorpus {
        JournalCorpus(journal.entries, interpretations: journal.interpretations)
    }

    private func start(_ operation: @escaping @MainActor () async throws -> Void) {
        let id = UUID()
        workID = id
        busy = true
        problem = nil
        work = Task { [weak self] in
            defer {
                if let self, self.workID == id {
                    self.busy = false
                    self.work = nil
                    self.workID = nil
                }
            }
            do { try await operation() }
            catch is CancellationError {}
            catch {
                if let self, !Task.isCancelled, self.workID == id { self.problem = error }
            }
        }
    }

    private func generate(_ transfer: Transfer, language: InterfaceLanguage, client: ClientFactory) async throws {
        try Task.checkCancellation()
        guard journal.assistantRevision == transfer.revision else { throw WikiError.staleSources }
        let prepared = transfer.request
        let result = try await assistant.run(prepared, client: client(transfer.connection), model: transfer.connection.model)
        try Task.checkCancellation()
        guard journal.assistantRevision == transfer.revision else { throw WikiError.staleSources }
        switch result {
        case let .chat(turn):
            var thread = threads[transfer.scope] ?? Thread()
            thread.turns.append(turn)
            thread.turns = Array(thread.turns.suffix(limits.historyTurns))
            threads[transfer.scope] = thread
            recentScopes.removeAll { $0 == transfer.scope }
            recentScopes.append(transfer.scope)
            if recentScopes.count > limits.conversations { threads.removeValue(forKey: recentScopes.removeFirst()) }
            latestTurn = turn
        case let .wiki(note):
            let notes = try await wiki.ingest(note, in: currentCorpus, language: language)
            guard journal.assistantRevision == transfer.revision else {
                await refreshWiki(language: language)
                throw WikiError.staleSources
            }
            self.notes = notes
        }
    }
}

private extension JournalAssistantWorkspace.Operation {
    var analyzesWiki: Bool {
        if case .wiki = self { return true }
        return false
    }
}
