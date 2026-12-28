@testable import DreamAtlas
import DreamAtlasAI
import DreamAtlasCore
import DreamAtlasWiki
import Foundation
import Testing

@MainActor @Test func remoteChatNeedsApprovalAndSeparateWikiConsent() async throws {
    let fixture = try AssistantWorkspaceFixture()
    defer { fixture.clean() }
    let workspace = fixture.workspace
    let id = fixture.store.entry.id
    var transfers = 0
    await workspace.refreshWiki(language: .english)

    workspace.begin(.wiki(id), scope: .dream(id), connection: fixture.local, includeWiki: true, language: .english) { _ in
        WorkspaceModel(response: AssistantWorkspaceFixture.analysis)
    }
    try await settled(workspace)
    #expect(workspace.notes.count == 1)

    workspace.begin(.chat("What does the bridge suggest?"), scope: .journal, connection: fixture.remote,
                    includeWiki: true, language: .english) { _ in
        Issue.record("The remote client was created before consent")
        return WorkspaceModel(response: "Unexpected")
    }
    try await settled(workspace)
    let pending = try #require(workspace.pending)
    #expect(pending.request.includesWiki)
    #expect(pending.request.input.contains("A possible transition"))
    #expect(workspace.turns(in: .journal).isEmpty)
    #expect(!workspace.authorize(pending, allowWiki: false, language: .english) { _ in
        transfers += 1
        return WorkspaceModel(response: "Unexpected")
    })
    #expect(transfers == 0)
    #expect(workspace.authorize(pending, allowWiki: true, language: .english) { _ in
        transfers += 1
        return WorkspaceModel(response: "The bridge suggests change [S1].")
    })
    try await settled(workspace)
    #expect(transfers == 1)
    #expect(workspace.turns(in: .journal).first?.answer == "The bridge suggests change [S1].")
    #expect(workspace.turns(in: .dream(id)).isEmpty)
}

@MainActor @Test func applyingWikiTagsIsExplicitAndAContentEditDiscardsThePreview() async throws {
    let fixture = try AssistantWorkspaceFixture()
    defer { fixture.clean() }
    let workspace = fixture.workspace
    let journal = workspace.journal
    let id = fixture.store.entry.id
    await workspace.refreshWiki(language: .english)

    workspace.begin(.wiki(id), scope: .dream(id), connection: fixture.local, includeWiki: true, language: .english) { _ in
        WorkspaceModel(response: AssistantWorkspaceFixture.analysis)
    }
    try await settled(workspace)
    let note = try #require(workspace.notes.first)
    #expect(note.tags == ["bridge", "transition"])
    #expect(journal.entries.first?.tags.isEmpty == true)
    #expect(throws: WikiError.staleSources) { try workspace.apply(["invented"], from: note) }
    try workspace.apply(["bridge"], from: note)
    #expect(journal.entries.first?.tags == ["bridge"])
    #expect(fixture.store.entry.dream.body == "I crossed a bridge.")
    await workspace.refreshWiki(language: .english)
    #expect(workspace.notes.count == 1)

    workspace.begin(.chat("Bridge"), scope: .journal, connection: fixture.remote, includeWiki: false, language: .english) { _ in
        Issue.record("Remote preparation must not create a client")
        return WorkspaceModel(response: "")
    }
    try await settled(workspace)
    let pending = try #require(workspace.pending)
    journal.open(id)
    journal.beginEditing()
    var edited = try #require(journal.draft)
    edited.body = "The road ended in a forest."
    journal.update(edited)
    journal.save()
    await workspace.refreshWiki(language: .english)
    #expect(workspace.notes.isEmpty)
    #expect(workspace.pending == nil)
    #expect(!workspace.authorize(pending, allowWiki: true, language: .english) { _ in
        Issue.record("A stale preview must not create a client")
        return WorkspaceModel(response: "")
    })
}

@MainActor @Test func remoteChatAboutOneDreamUsesTheStoredCloudPermission() async throws {
    let fixture = try AssistantWorkspaceFixture()
    defer { fixture.clean() }
    let scope = ConversationScope.dream(fixture.store.entry.id)
    fixture.workspace.begin(.chat("What did I cross?"), scope: scope, connection: fixture.remote,
                            includeWiki: false, language: .english) { _ in
        WorkspaceModel(response: "You crossed a bridge.")
    }
    try await settled(fixture.workspace)
    #expect(fixture.workspace.pending == nil)
    #expect(fixture.workspace.turns(in: scope).first?.answer == "You crossed a bridge.")
}

@MainActor private func settled(_ workspace: JournalAssistantWorkspace) async throws {
    let end = ContinuousClock.now.advanced(by: .seconds(5))
    while workspace.busy, ContinuousClock.now < end { try await Task.sleep(for: .milliseconds(5)) }
    try #require(!workspace.busy)
}

@MainActor private struct AssistantWorkspaceFixture {
    static let analysis = #"{"tags":["bridge","transition"],"topics":[{"name":"Bridge","summary":"A possible transition"}],"aliases":[],"links":[]}"#

    let workspace: JournalAssistantWorkspace
    let store: AssistantDreamStore
    let folder: URL
    let suite: String
    let defaults: UserDefaults
    let local = JournalAssistantConnection(destination: .local(.ollama, port: 11434),
                                            model: "fixture-local", limits: .defaults)
    let remote: JournalAssistantConnection

    init() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        suite = "DreamAtlasTests.Assistant.\(UUID().uuidString)"
        defaults = try #require(UserDefaults(suiteName: suite))
        let preferences = RemoteAIPreferences(limits: .defaults, defaults: defaults)
        preferences.enabled = true
        preferences.cloudConsent.allowed = true
        preferences.model = "fixture-remote"
        let selection = try #require(preferences.activeSelection)
        remote = JournalAssistantConnection(destination: .remote(selection), model: selection.model, limits: .defaults)
        let store = AssistantDreamStore()
        self.store = store
        workspace = JournalAssistantWorkspace(journal: try JournalSession(store: store, limits: .defaults),
                                              wikiFolder: folder.appendingPathComponent("wiki"), limits: .defaults)
    }

    func clean() {
        workspace.cancel()
        defaults.removePersistentDomain(forName: suite)
        try? FileManager.default.removeItem(at: folder)
    }
}

@MainActor private final class AssistantDreamStore: DreamStore {
    private(set) var entry = DreamEntry(id: UUID(),
                                       dream: DreamDraft(title: "Blue Bridge", body: "I crossed a bridge."),
                                       revision: 1)

    func summaries() throws -> [DreamSummary] { [entry.summary] }
    func entry(id: UUID) throws -> DreamEntry {
        guard id == entry.id else { throw JournalError.openFailed }
        return entry
    }

    func save(_ draft: DreamDraft, replacing original: DreamEntry?) throws -> DreamEntry {
        guard original?.revision == entry.revision else { throw JournalError.entryChanged }
        entry = DreamEntry(id: entry.id, dream: draft, revision: entry.revision + 1)
        return entry
    }

    func delete(_ entry: DreamEntry) throws { throw JournalError.deleteFailed }
}

private struct WorkspaceModel: DreamAIClient {
    let limits = LocalAILimits.defaults
    let response: String

    func complete(model: String, instructions: String, input: String, output: DreamAIOutput) async throws -> String {
        response
    }
}
