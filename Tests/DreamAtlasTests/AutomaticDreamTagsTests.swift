@testable import DreamAtlas
import DreamAtlasAI
import DreamAtlasCore
import Foundation
import Testing

@MainActor @Test func tagsUntaggedSavedAndRestoredDreamsUsingOnlyStoryText() async throws {
    let restored = dream("Unpublished title", body: "I crossed a bridge.")
    let tagged = dream("Already tagged", body: "I crossed a #bridge.")
    let archived = dream("Archived", body: "I saw a tower.", archived: true)
    let fixture = try TaggingFixture(entries: [restored, tagged, archived])
    defer { fixture.clean() }
    #expect(fixture.preferences.route == .local)
    #expect(!fixture.preferences.enabled)
    #expect(fixture.tagger.startupCandidates.isEmpty)

    fixture.preferences.enabled = true
    #expect(fixture.tagger.startupCandidates == [restored.id])
    #expect(await fixture.probe.inputs.isEmpty)
    fixture.tagger.enqueue(fixture.tagger.startupCandidates, language: .english)
    try await waitFor { fixture.tagger.status != .working }
    #expect(fixture.journal.entries.first { $0.id == restored.id }?.tags == ["bridge"])

    fixture.journal.newDream()
    fixture.journal.update(DreamDraft(title: "New title", body: "A bridge led toward the hills."))
    let saved = try #require(fixture.journal.save())
    fixture.tagger.didSave(saved, language: .english)
    try await waitFor { fixture.tagger.status != .working }
    #expect(fixture.journal.selectedEntry?.summary.tags == ["bridge"])
    #expect(fixture.journal.selectedEntry?.dream.body == saved.dream.body)
    fixture.tagger.didSave(tagged, language: .english)
    #expect(fixture.tagger.status != .working)
    let payloads = await fixture.probe.inputs
    #expect(try payloads.map {
        try JSONDecoder().decode([String: String].self, from: Data($0.utf8))
    } == [["story": "I crossed a bridge."], ["story": "A bridge led toward the hills."]])
}

@MainActor @Test func requiresCloudPermissionAndRejectsLateTagResultsAfterRevocation() async throws {
    let entry = dream("Remote candidate", body: "A bridge in the fog.")
    let fixture = try TaggingFixture(entries: [entry], blocks: true)
    defer { fixture.clean() }
    fixture.preferences.enabled = true
    fixture.preferences.route = .remote
    fixture.remote.enabled = true
    fixture.remote.model = "fixture-remote"
    #expect(fixture.tagger.startupCandidates.isEmpty)
    fixture.tagger.didSave(entry, language: .english)
    #expect(await fixture.probe.inputs.isEmpty)

    fixture.remote.cloudConsent.allowed = true
    #expect(fixture.tagger.startupCandidates == [entry.id])
    fixture.tagger.enqueue([entry.id], language: .english)
    try await waitFor { await fixture.probe.isWaiting }
    fixture.remote.cloudConsent.allowed = false
    fixture.remote.cloudConsent.allowed = true
    await fixture.probe.release()
    try await waitFor { fixture.tagger.status != .working }
    #expect(fixture.journal.entries.first?.tags.isEmpty == true)

    fixture.tagger.didSave(entry, language: .english)
    try await waitFor { await fixture.probe.isWaiting }
    await fixture.probe.release()
    try await waitFor { fixture.tagger.status != .working }
    #expect(fixture.journal.entries.first?.tags == ["bridge"])
}

@MainActor @Test func skipsAutomaticTagsIfTheDreamWasEditedWhileTheModelWasRunning() async throws {
    let entry = dream("Revision test", body: "A bridge above an empty road.")
    let fixture = try TaggingFixture(entries: [entry], blocks: true)
    defer { fixture.clean() }
    fixture.preferences.enabled = true
    fixture.tagger.enqueue([entry.id], language: .english)
    try await waitFor { await fixture.probe.isWaiting }

    fixture.journal.open(entry.id)
    fixture.journal.beginEditing()
    fixture.journal.update(DreamDraft(title: entry.dream.title, body: "Now I’m on a train."))
    _ = try #require(fixture.journal.save())
    await fixture.probe.release()
    try await waitFor { fixture.tagger.status != .working }
    #expect(fixture.journal.selectedEntry?.summary.tags.isEmpty == true)
    #expect(fixture.journal.selectedEntry?.dream.body == "Now I’m on a train.")
}

@MainActor private func waitFor(_ predicate: () async -> Bool) async throws {
    let deadline = ContinuousClock.now + .seconds(2)
    while !(await predicate()), ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(5))
    }
    try #require(await predicate())
}

private func dream(_ title: String, body: String, archived: Bool = false) -> DreamEntry {
    DreamEntry(id: UUID(), dream: DreamDraft(title: title, body: body), revision: 1, isArchived: archived)
}

@MainActor private struct TaggingFixture {
    let journal: JournalSession
    let preferences: AutomaticTagPreferences
    let remote: RemoteAIPreferences
    let tagger: AutomaticDreamTags
    let probe: TagProbe
    let suite: String
    let defaults: UserDefaults

    init(entries: [DreamEntry], blocks: Bool = false) throws {
        suite = "DreamAtlasTests.AutomaticTags.\(UUID().uuidString)"
        defaults = try #require(UserDefaults(suiteName: suite))
        journal = try JournalSession(store: TaggingDreamStore(entries), limits: .defaults)
        preferences = AutomaticTagPreferences(defaults: defaults)
        let local = LocalAIPreferences(limits: .defaults, defaults: defaults)
        local.enabled = true
        local.model = "fixture-local"
        remote = RemoteAIPreferences(limits: .defaults, defaults: defaults)
        let probe = TagProbe(blocks: blocks)
        self.probe = probe
        tagger = AutomaticDreamTags(journal: journal, preferences: preferences, local: local, remote: remote) { _ in probe }
    }

    func clean() {
        tagger.cancel()
        defaults.removePersistentDomain(forName: suite)
    }
}

private actor TagProbe: DreamAIClient {
    nonisolated let limits = LocalAILimits.defaults
    let blocks: Bool
    private(set) var inputs: [String] = []
    private var waiting: CheckedContinuation<Void, Never>?

    init(blocks: Bool) { self.blocks = blocks }
    var isWaiting: Bool { waiting != nil }

    func complete(model: String, instructions: String, input: String, output: DreamAIOutput) async throws -> String {
        inputs.append(input)
        if blocks { await withCheckedContinuation { waiting = $0 } }
        return ##"{"tags":["#Bridge","bridge"]}"##
    }

    func release() {
        waiting?.resume()
        waiting = nil
    }
}

@MainActor private final class TaggingDreamStore: DreamStore {
    private var entries: [UUID: DreamEntry]

    init(_ entries: [DreamEntry]) { self.entries = Dictionary(uniqueKeysWithValues: entries.map { ($0.id, $0) }) }
    func summaries() throws -> [DreamSummary] { entries.values.map(\.summary) }
    func entry(id: UUID) throws -> DreamEntry {
        guard let entry = entries[id] else { throw JournalError.openFailed }
        return entry
    }
    func save(_ draft: DreamDraft, replacing original: DreamEntry?) throws -> DreamEntry {
        let entry = DreamEntry(id: original?.id ?? UUID(), dream: draft, revision: (original?.revision ?? 0) + 1)
        entries[entry.id] = entry
        return entry
    }
    func delete(_ entry: DreamEntry) throws { entries[entry.id] = nil }
}
