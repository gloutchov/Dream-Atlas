@testable import DreamAtlasAI
import DreamAtlasCore
import DreamAtlasWiki
import Foundation
import Testing

@Test func chatUsesOnlyTheSelectedDreamAndItsSavedInterpretations() async throws {
    let source = assistantDream(title: "Blue Bridge", text: "A private draft would be excluded. A saved blue bridge appears.")
    let unrelated = assistantDream(title: "Garden", text: "Unrelated garden text.")
    let reflection = try #require(InterpretationContent(text: "The bridge suggests a transition.", tags: ["bridge"]))
    let interpretation = DreamInterpretation(dreamID: source.id, content: reflection)
    let corpus = JournalCorpus([source.summary, unrelated.summary], interpretations: [interpretation])
    let assistant = JournalAssistant(limits: .defaults)
    let request = try await assistant.prepareChat(question: "What does the bridge suggest?", scope: .dream(source.id),
                                                  corpus: corpus, wiki: [], history: [], includeWiki: true,
                                                  model: .defaults, language: .english)
    #expect(request.input.contains("blue bridge appears"))
    #expect(request.input.contains("bridge suggests a transition"))
    #expect(!request.input.contains("Unrelated garden"))
    #expect(!request.input.contains(source.id.uuidString))
    #expect(request.citations.map(\.id) == ["S1", "S2"])
    #expect(request.citations.flatMap(\.sources).map(\.id) == [
        JournalSourceID(.dream, source.id), JournalSourceID(.interpretation, interpretation.id)
    ])
}

@Test func journalSearchFindsAnOlderRelevantPassageInALargeArchive() async throws {
    let filler = (1...3_000).map { assistantDream(title: "Dream \($0)", text: "An ordinary street.") }
    let text = String(repeating: "A distant quiet night. ", count: 260) + "A bright lighthouse appears at the end."
    let older = assistantDream(title: "An Island", text: text)
    let corpus = JournalCorpus((filler + [older]).map(\.summary), interpretations: [])
    let assistant = JournalAssistant(limits: .defaults)
    let request = try await assistant.prepareChat(question: "Lighthouse", scope: .journal, corpus: corpus, wiki: [],
                                                  history: [], includeWiki: true, model: .defaults, language: .english)
    #expect(request.input.contains("lighthouse appears"))
    #expect(request.citations.first?.sources.first?.id == JournalSourceID(.dream, older.id))
    #expect(request.input.utf8.count + request.instructions.utf8.count <= LocalAILimits.defaults.storyBytes)
    #expect(request.citations.count <= AssistantLimits.defaults.sources)
}

@Test func remoteHistoryDerivedFromWikiRequiresItsOwnConsent() async throws {
    let dream = assistantDream(title: "Bridge", text: "I crossed a bridge.")
    let corpus = JournalCorpus([dream.summary], interpretations: [])
    let assistant = JournalAssistant(limits: .defaults)
    let analyze = try await assistant.prepareWiki(dream: dream.id, corpus: corpus, model: .defaults, language: .english)
    let analysis = #"{"tags":["bridge"], "topics":[{"name":"Crossing","summary":"Private derived wiki extract"}],"aliases":[],"links":[]}"#
    let wikiClient = AssistantFixtureClient(result: analysis)
    let result = try await assistant.run(analyze, client: wikiClient, model: "fixture")
    guard case let .wiki(note) = result else { Issue.record("Expected a wiki note"); return }
    #expect(note.tags == ["bridge"])
    let history = [JournalChatTurn(question: "Earlier", answer: "Private derived history", citations: [], containsWiki: true)]
    let noWiki = try await assistant.prepareChat(question: "Bridge", scope: .journal, corpus: corpus,
                                                wiki: [note], history: history, includeWiki: false,
                                                model: .defaults, language: .english)
    #expect(!noWiki.includesWiki)
    #expect(!noWiki.input.contains("Private derived"))
    let withWiki = try await assistant.prepareChat(question: "Bridge", scope: .journal, corpus: corpus,
                                                  wiki: [note], history: history, includeWiki: true,
                                                  model: .defaults, language: .english)
    #expect(withWiki.includesWiki)
    #expect(withWiki.input.contains("Private derived wiki extract"))
    #expect(withWiki.input.contains("Private derived history"))
}

@Test func emptyArchiveAndSmallModelBudgetsAreHandledBeforeGeneration() async throws {
    let assistant = JournalAssistant(limits: .defaults)
    let corpus = JournalCorpus([], interpretations: [])
    let request = try await assistant.prepareChat(question: "Dream themes", scope: .journal, corpus: corpus,
                                                  wiki: [], history: [], includeWiki: true,
                                                  model: .defaults, language: .italian)
    #expect(request.citations.isEmpty)
    #expect(request.instructions.contains("Italian"))
    let small = LocalAIGenerationOptions(temperature: 0, contextTokens: 512, outputTokens: 128, timeoutSeconds: 30)
    let limits = LocalAILimits.defaults.applying(storyBytes: 6_000, generation: small)
    await #expect(throws: JournalAssistantError.budget) {
        try await assistant.prepareChat(question: "Dream themes", scope: .journal, corpus: corpus, wiki: [],
                                        history: [], includeWiki: true, model: limits, language: .italian)
    }
}

private struct AssistantFixtureClient: DreamAIClient {
    let limits = LocalAILimits.defaults
    let result: String

    func complete(model: String, instructions: String, input: String, output: DreamAIOutput) async throws -> String {
        #expect(output == .wiki)
        #expect(input.contains("I crossed a bridge."))
        return result
    }
}

private func assistantDream(title: String, text: String) -> DreamEntry {
    DreamEntry(id: UUID(), dream: DreamDraft(title: title, body: text), revision: 1)
}
