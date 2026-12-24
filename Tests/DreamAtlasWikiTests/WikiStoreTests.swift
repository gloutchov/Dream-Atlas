import DreamAtlasCore
@testable import DreamAtlasWiki
import Foundation
import Testing

@Test func wikiIngestsAndInvalidatesSourceChangesAcrossLaunches() async throws {
    let parent = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: parent) }
    let folder = parent.appendingPathComponent("wiki")
    let first = fixture("I crossed a blue bridge.")
    let second = fixture("I saw the same bridge beyond the sea.")
    let dates = Date(timeIntervalSince1970: 123_456)
    let reading = try #require(InterpretationContent(text: "The bridge may mark a transition.", tags: ["change"]))
    let interpretation = DreamInterpretation(dreamID: first.id, createdAt: dates, content: reading)
    let corpus = JournalCorpus([first.summary, second.summary], interpretations: [interpretation])
    let anchor = try #require(corpus[JournalSourceID(.dream, first.id)])
    let linked = try #require(corpus[JournalSourceID(.interpretation, interpretation.id)])
    let related = try #require(corpus[JournalSourceID(.dream, second.id)])
    let note = try exampleAnalysis().validated(anchor: first.id, sources: [anchor, linked, related])

    let store = JournalWikiStore(folder: folder, limits: .defaults)
    #expect(try await store.current(in: corpus, language: .english).isEmpty)
    #expect(try await store.ingest(note, in: corpus, language: .english) == [note])
    let reopened = JournalWikiStore(folder: folder, limits: .defaults)
    #expect(try await reopened.current(in: corpus, language: .english) == [note])
    let start = try edition(folder)
    let index = try String(contentsOf: start.appendingPathComponent("index.md"), encoding: .utf8)
    #expect(index.contains("themes/"))
    #expect(index.contains("notes/"))
    let article = try String(contentsOf: start.appendingPathComponent("notes/\(first.id.uuidString.lowercased()).md"),
                             encoding: .utf8)
    #expect(article.contains("&lt;script&gt;"))
    #expect(!article.contains("<script>"))
    #expect(article.contains(linked.id.key))
    #expect(article.contains(related.id.key))

    var changed = first.dream
    changed.body = "The bridge became a forest."
    let updated = DreamEntry(id: first.id, dream: changed, revision: first.revision + 1)
    let revised = JournalCorpus([updated.summary, second.summary], interpretations: [interpretation])
    #expect(try await reopened.current(in: revised, language: .english).isEmpty)
    await #expect(throws: WikiError.staleSources) { try await reopened.ingest(note, in: revised, language: .english) }
    #expect(!FileManager.default.fileExists(atPath: start.path))
    let final = try edition(folder)
    let log = try String(contentsOf: final.appendingPathComponent("log.md"), encoding: .utf8)
    #expect(log.contains("ingest | 1"))
    #expect(log.contains("invalidate | 1"))
    #expect(!log.contains(first.dream.title))
}

@Test func suggestionsForAnUntaggedDreamValidateAliasesAndEvidence() throws {
    let dream = fixture("A lighthouse and a bridge.")
    let other = fixture("An arch over a river with #bridge and #crossing.")
    let content = try #require(InterpretationContent(text: "The crossing suggests a choice.", tags: ["bridge"]))
    let reading = DreamInterpretation(dreamID: dream.id, content: content)
    let corpus = JournalCorpus([dream.summary, other.summary], interpretations: [reading])
    let sources = try [
        #require(corpus[JournalSourceID(.dream, dream.id)]),
        #require(corpus[JournalSourceID(.interpretation, reading.id)]),
        #require(corpus[JournalSourceID(.dream, other.id)])
    ]
    let note = try exampleAnalysis().validated(anchor: dream.id, sources: sources)
    #expect(dream.summary.tags.isEmpty)
    #expect(note.tags == ["bridge", "transition"])
    #expect(note.aliases.map(\.synonym) == ["crossing"])
    #expect(note.links.count == 2)
    #expect(note.links[0].to == sources[1].id)
    #expect(note.links[1].to == sources[2].id)
}

@Test func wikiRejectsSymlinkAndRemovesDeletedSourcesFromWiki() async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: root) }
    let external = root.appendingPathComponent("original")
    try FileManager.default.createDirectory(at: external, withIntermediateDirectories: false)
    let alias = root.appendingPathComponent("alias")
    try FileManager.default.createSymbolicLink(at: alias, withDestinationURL: external)
    let store = JournalWikiStore(folder: alias, limits: .defaults)
    let source = fixture("A first bridge.")
    let corpus = JournalCorpus([source.summary], interpretations: [])
    await #expect(throws: WikiError.unavailable) { try await store.current(in: corpus, language: .italian) }
    #expect(try FileManager.default.contentsOfDirectory(atPath: external.path).isEmpty)

    let legitimate = JournalWikiStore(folder: root.appendingPathComponent("wiki"), limits: .defaults)
    let note = try exampleAnalysis().validated(anchor: source.id, sources: [#require(corpus[JournalSourceID(.dream, source.id)])])
    _ = try await legitimate.ingest(note, in: corpus, language: .italian)
    let empty = JournalCorpus([], interpretations: [])
    #expect(try await legitimate.current(in: empty, language: .italian).isEmpty)
}

private func fixture(_ text: String) -> DreamEntry {
    DreamEntry(id: UUID(), dream: DreamDraft(title: "Blue Bridge", body: text), revision: 1)
}

private func edition(_ folder: URL) throws -> URL {
    let pointer = try String(contentsOf: folder.appendingPathComponent("current"), encoding: .utf8)
    return folder.appendingPathComponent("edition-" + pointer.lowercased())
}

private func exampleAnalysis() throws -> WikiAnalysis {
    try JSONDecoder().decode(WikiAnalysis.self, from: Data("""
    {"tags":["#Bridge","transition"],"topics":[{"name":"Crossing","summary":"A bridge <script> represents a possible crossing."}],
     "aliases":[{"tag":"bridge","synonym":"crossing"},{"tag":"bridge","synonym":"invented"}],
     "links":[{"from":"S1","to":"S2","reason":"A shared transition."},
              {"from":"S2","to":"S3","reason":"Both mention the bridge."},
              {"from":"S1","to":"S99","reason":"An invented source."}]}
    """.utf8))
}
