@testable import DreamAtlas
import DreamAtlasBlog
import DreamAtlasCore
import Foundation
import Testing

@MainActor @Test func generatesAnEditionWithMoreThanFiftySelectedStories() async throws {
    let entries = (1...51).map { number in
        DreamEntry(id: UUID(), dream: DreamDraft(title: "Story \(number)"), revision: 1)
    }
    let store = BlogTestStore(entries)
    let composer = BlogComposer(journal: try JournalSession(store: store, limits: .defaults))

    #expect(!composer.hasSelection)
    composer.generate(title: "Test blog", language: .english)
    #expect(composer.issue == .noPosts)

    for entry in entries { composer.select(true, dreamID: entry.id) }
    #expect(entries.allSatisfy { composer.includes($0.id) })
    #expect(composer.issue == nil)
    #expect(store.entryReads == 0)
    composer.generate(title: "Test blog", language: .english)
    try await waitForGeneration(composer)
    #expect(composer.issue == nil)
    #expect(composer.site?.postTitles.count == 51)
    #expect(store.entryReads == 51)
    #expect(entries.allSatisfy { composer.includes($0.id) })

    for entry in entries { composer.select(false, dreamID: entry.id) }
    #expect(!composer.hasSelection)
    #expect(composer.issue == nil)
}

@MainActor @Test func previewsAndExportsOnlySelectedSavedStoriesWithAllTheirImages() async throws {
    let png = try #require(Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+a5xsAAAAASUVORK5CYII="))
    let images = ["First caption", "Second caption"].map { DreamImage(data: png, caption: $0) }
    let excludedImage = DreamImage(data: png, caption: "Excluded caption")
    let included = DreamEntry(id: UUID(), dream: DreamDraft(title: "Included", body: "Saved text", images: images), revision: 1)
    let excluded = DreamEntry(id: UUID(), dream: DreamDraft(title: "Excluded", images: [excludedImage]), revision: 1)
    let store = BlogTestStore([included, excluded])
    let journal = try JournalSession(store: store, limits: .defaults)
    let composer = BlogComposer(journal: journal)
    journal.open(included.id)
    journal.beginEditing()
    journal.update(DreamDraft(title: "Draft only"))

    for id in [included.id, excluded.id] { composer.select(true, dreamID: id) }
    composer.generate(title: "Test blog", language: .english)
    try await waitForGeneration(composer)
    let full = try #require(composer.site)
    #expect(full.files.keys.contains { $0.hasPrefix("assets/excluded-1.") })
    let excludedFile = try #require(full.files["posts/excluded.html"])
    let excludedHTML = try excludedFile.read()
    #expect(String(decoding: excludedHTML, as: UTF8.self).contains("Excluded caption"))

    composer.select(false, dreamID: excluded.id)
    #expect(composer.site == nil)
    #expect(composer.includes(included.id))
    #expect(!composer.includes(excluded.id))
    composer.generate(title: "Test blog", language: .english)
    try await waitForGeneration(composer)
    let site = try #require(composer.site)
    #expect(site.postTitles == ["Included"])
    #expect(site.files["posts/excluded.html"] == nil)
    #expect(!site.files.keys.contains { $0.hasPrefix("assets/excluded-1.") })

    let parent = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: parent) }
    let exported = try BlogExporter.write(site, inside: parent)
    let imagePaths = site.files.keys.filter { $0.hasPrefix("assets/included-") }
    #expect(imagePaths.count == 2)
    for path in ["posts/included.html"] + imagePaths {
        let url = try #require(URL(string: "dream-atlas-blog://edition/\(path)"))
        let preview = try #require(site.previewFile(at: url))
        #expect(try Data(contentsOf: exported.appendingPathComponent(path)) == preview.read())
        if preview.format == .html {
            let html = String(decoding: try preview.read(), as: UTF8.self)
            #expect(html.contains("Saved text"))
            #expect(!html.contains("Draft only"))
            #expect(html.contains("<figcaption>First caption</figcaption>"))
            #expect(html.contains("<figcaption>Second caption</figcaption>"))
        }
    }
    #expect(try !FileManager.default.contentsOfDirectory(atPath: exported.appendingPathComponent("assets").path)
        .contains { $0.hasPrefix("excluded-") })
}

@MainActor @Test func reportsUnreadableImagesAndAllowsRetryWithoutClearingSelections() async throws {
    let image = DreamImage(data: Data(repeating: 0, count: 21))
    let illustrated = DreamEntry(id: UUID(), dream: DreamDraft(title: "Illustrated", images: [image]), revision: 1)
    let plain = DreamEntry(id: UUID(), dream: DreamDraft(title: "Plain"), revision: 1)
    let journal = try JournalSession(store: BlogTestStore([illustrated, plain]), limits: .defaults)
    let composer = BlogComposer(journal: journal)
    composer.select(true, dreamID: illustrated.id)
    composer.select(true, dreamID: plain.id)
    composer.generate(title: "Test blog", language: .italian)
    try await waitForGeneration(composer)
    #expect(composer.issue == .invalidImage)
    #expect(composer.site == nil)
    #expect(composer.includes(illustrated.id) && composer.includes(plain.id))

    composer.select(false, dreamID: illustrated.id)
    composer.generate(title: "Test blog", language: .italian)
    try await waitForGeneration(composer)
    #expect(composer.issue == nil)
    #expect(composer.site?.postTitles == ["Plain"])
    #expect(composer.includes(plain.id))
}

@MainActor
private func waitForGeneration(_ composer: BlogComposer) async throws {
    let deadline = ContinuousClock.now + .seconds(5)
    while composer.busy != nil && ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(10))
    }
    try #require(composer.busy == nil)
}

private final class BlogTestStore: DreamStore {
    private let entries: [UUID: DreamEntry]
    private(set) var entryReads = 0

    init(_ entries: [DreamEntry]) {
        self.entries = Dictionary(uniqueKeysWithValues: entries.map { ($0.id, $0) })
    }

    func summaries() throws -> [DreamSummary] { entries.values.map(\.summary) }

    func entry(id: UUID) throws -> DreamEntry {
        entryReads += 1
        guard let entry = entries[id] else { throw JournalError.openFailed }
        return entry
    }

    func save(_ draft: DreamDraft, replacing entry: DreamEntry?) throws -> DreamEntry { throw JournalError.saveFailed }
    func delete(_ entry: DreamEntry) throws { throw JournalError.deleteFailed }
}
