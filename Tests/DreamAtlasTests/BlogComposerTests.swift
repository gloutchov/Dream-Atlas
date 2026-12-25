@testable import DreamAtlas
@testable import DreamAtlasAI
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

@MainActor @Test func archiveIncludesOnlyOmittedPriorYearPublicTitles() async throws {
    let active = ["Included", "Local edit", "Current omitted", "Never public"].map { title in
        DreamEntry(id: UUID(), dream: DreamDraft(title: title, body: "Synthetic body"), revision: 1)
    }
    let archived = DreamEntry(id: UUID(), dream: DreamDraft(title: "Private archive"),
                              revision: 2, isArchived: true)
    let store = BlogTestStore(active + [archived])
    let composer = BlogComposer(journal: try JournalSession(store: store, limits: .defaults))
    let records: [UUID: BlogPublicationHistory.Record] = [
        active[0].id: .init(year: 2024, title: "Included old title", publishedAt: nil),
        active[1].id: .init(year: 2025, title: "<Old public title>", publishedAt: nil),
        active[2].id: .init(year: 2026, title: "Current omitted", publishedAt: nil),
        archived.id: .init(year: 2024, title: "Archived public title", publishedAt: nil),
        UUID(): .init(year: 2022, title: "Removed from journal", publishedAt: nil),
    ]
    composer.select(true, dreamID: active[0].id)
    let entries = composer.archiveEntries(records: records, before: 2026)
    #expect(entries == [BlogArchiveEntry(year: 2025, title: "<Old public title>")])

    composer.select(true, dreamID: archived.id)
    composer.generate(title: "Review", language: .italian)
    #expect(composer.issue == .loadFailed)
    #expect(composer.site == nil)
    #expect(store.entryReads == 0)
    composer.select(false, dreamID: archived.id)

    composer.generate(title: "Review", language: .italian)
    try await waitForGeneration(composer)
    #expect(composer.site?.files[BlogSite.archivePath] == nil)

    composer.generate(title: "Review", language: .italian, archive: entries)
    try await waitForGeneration(composer)
    let site = try #require(composer.site)
    #expect(site.postTitles == ["Included"])
    #expect(site.archivedPostCount == 1)
    let archiveFile = try #require(site.files[BlogSite.archivePath])
    let archive = String(decoding: try archiveFile.read(), as: UTF8.self)
    #expect(archive.contains("<h2>2025</h2>"))
    #expect(archive.contains("&lt;Old public title&gt;"))
    #expect(!archive.contains("Local edit") && !archive.contains("Synthetic body") && !archive.contains("posts/"))
    #expect(!archive.contains(active[1].id.uuidString))
    let homeFile = try #require(site.files[BlogSite.homePath])
    #expect(String(decoding: try homeFile.read(), as: UTF8.self).contains("href=\"archive.html\">Cosa ti sei perso…"))
    let parent = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: parent) }
    let exported = try BlogExporter.write(site, inside: parent)
    #expect(try Data(contentsOf: exported.appendingPathComponent(BlogSite.archivePath)) == archiveFile.read())
}

@MainActor @Test(arguments: [
    (InterfaceLanguage.italian, "Vai al sito principale"),
    (InterfaceLanguage.english, "Go to the main website"),
])
func previewsAndExportsTheMainWebsiteLinkOnEveryPage(language: InterfaceLanguage, label: String) async throws {
    let entry = DreamEntry(id: UUID(), dream: DreamDraft(title: "Synthetic story"), revision: 1)
    let store = BlogTestStore([entry])
    let composer = BlogComposer(journal: try JournalSession(store: store, limits: .defaults))
    composer.select(true, dreamID: entry.id)
    composer.generate(title: "Review", language: language, siteURL: "file:///tmp/site")
    try await waitForGeneration(composer)
    #expect(composer.issue == .invalidSiteURL)
    #expect(composer.site == nil)

    composer.generate(title: "Review", language: language, siteURL: " https://example.test/site?a=1&b=2 ",
                      archive: [BlogArchiveEntry(year: 2024, title: "Synthetic archive title")])
    try await waitForGeneration(composer)
    let site = try #require(composer.site)
    let parent = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: parent) }
    let exported = try BlogExporter.write(site, inside: parent)

    let logoPath = try #require(site.files.keys.first { $0.hasPrefix("assets/dream-atlas-logo-") })
    for path in [BlogSite.homePath, "posts/synthetic-story.html", BlogSite.archivePath] {
        let url = try #require(URL(string: "\(BlogSite.previewScheme)://\(BlogSite.previewHost)/\(path)"))
        let file = try #require(site.previewFile(at: url))
        let html = try file.read()
        let text = String(decoding: html, as: UTF8.self)
        let start = try #require(text.range(of: "<header class=\"masthead"))
        let end = try #require(text.range(of: "</header>", range: start.upperBound..<text.endIndex))
        let header = text[start.lowerBound..<end.upperBound]
        let logoRoot = path.hasPrefix("posts/") ? "../" : ""
        let logo = try #require(header.range(of: "class=\"masthead-logo\" src=\"\(logoRoot)\(logoPath)\""))
        let title = try #require(header.range(of: ">Review<"))
        let link = try #require(header.range(of: "class=\"site-link\" href=\"https://example.test/site?a=1&amp;b=2\" rel=\"noreferrer\" aria-label=\"\(label)\""))
        #expect(logo.upperBound < title.lowerBound && title.upperBound < link.lowerBound)
        #expect(text.components(separatedBy: "class=\"site-link\"").count == 2)
        #expect(text.contains("<svg viewBox=\"0 0 24 24\" aria-hidden=\"true\""))
        #expect(text.contains("<meta name=\"referrer\" content=\"no-referrer\">"))
        #expect(try Data(contentsOf: exported.appendingPathComponent(path)) == html)
    }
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
    private var entries: [UUID: DreamEntry]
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

    func save(_ draft: DreamDraft, replacing entry: DreamEntry?) throws -> DreamEntry {
        guard let entry, entries[entry.id]?.revision == entry.revision else { throw JournalError.entryChanged }
        let saved = DreamEntry(id: entry.id, dream: try draft.validated(limits: .defaults), revision: entry.revision + 1)
        entries[entry.id] = saved
        return saved
    }
    func delete(_ entry: DreamEntry) throws { throw JournalError.deleteFailed }
}

@MainActor @Test func reviewsConsentAndSavesOnlyTheAcceptedImageIntoTheSelectedPost() async throws {
    let source = DreamEntry(id: UUID(), dream: DreamDraft(title: "The paper lake", body: "A paper lake in winter."), revision: 1)
    let other = DreamEntry(id: UUID(), dream: DreamDraft(title: "Other post"), revision: 1)
    let store = BlogTestStore([source, other])
    let journal = try JournalSession(store: store, limits: .defaults)
    journal.open(other.id)
    journal.beginEditing()
    journal.update(DreamDraft(title: "Unsaved other post"))
    let response = try imageResponse()
    let probe = ImageSendProbe()
    let preferences = try await imagePreferences { request in
        if request.httpMethod == "GET" { return (200, imageCatalog) }
        await probe.recordSend()
        let body = try #require(request.httpBody)
        #expect(body.range(of: Data("paper lake in winter".utf8)) != nil)
        #expect(body.range(of: Data("Unsaved other post".utf8)) == nil)
        return (200, response)
    }
    let selection = try #require(preferences.selection)
    let session = BlogImageSession(journal: journal, source: source, language: .english, images: preferences,
                                   selection: selection)
    await session.send()
    session.review()
    session.back()
    await session.send()
    #expect(await probe.sends == 0)
    session.review()
    await session.send()
    #expect(await probe.sends == 1)
    guard case .preview = session.phase else { Issue.record("Expected image preview"); return }
    #expect(try store.entry(id: source.id).dream.images.isEmpty)
    session.caption = "Accepted winter illustration"
    #expect(session.save())
    #expect(!session.save())
    let updated = try store.entry(id: source.id)
    #expect(updated.dream.images.count == 1)
    #expect(updated.dream.images.first?.caption == "Accepted winter illustration")
    #expect(updated.dream.body == source.dream.body)
    #expect(journal.draft?.title == "Unsaved other post")
    #expect(try store.entry(id: other.id).dream.images.isEmpty)

    let composer = BlogComposer(journal: journal)
    composer.select(true, dreamID: source.id)
    composer.generate(title: "Synthetic blog", language: .english)
    try await waitForGeneration(composer)
    let site = try #require(composer.site)
    let html = try #require(site.files["posts/the-paper-lake.html"]).read()
    #expect(String(decoding: html, as: UTF8.self).contains("Accepted winter illustration"))
    #expect(site.files.keys.filter { $0.hasPrefix("assets/the-paper-lake-") }.count == 1)
}

@MainActor @Test func rejectsAnImageWhenItsSourceOrAccountChanges() async throws {
    let source = DreamEntry(id: UUID(), dream: DreamDraft(title: "Synthetic"), revision: 1)
    let store = BlogTestStore([source])
    let journal = try JournalSession(store: store, limits: .defaults)
    let response = try imageResponse()
    let probe = ImageSendProbe()
    let preferences = try await imagePreferences { request in
        if request.httpMethod == "GET" { return (200, imageCatalog) }
        await probe.recordSend()
        _ = try await store.save(DreamDraft(title: "Edited during generation"), replacing: source)
        return (200, response)
    }
    let initial = try #require(preferences.selection)
    let invalidated = BlogImageSession(journal: journal, source: source, language: .english, images: preferences,
                                       selection: initial)
    invalidated.review()
    preferences.credentialsChanged()
    await invalidated.send()
    #expect(await probe.sends == 0)
    #expect(!invalidated.save())

    let session = BlogImageSession(journal: journal, source: source, language: .english, images: preferences,
                                   selection: try #require(preferences.selection))
    session.review()
    await session.send()
    #expect(await probe.sends == 1)
    #expect(!session.save())
    #expect(try store.entry(id: source.id).dream.images.isEmpty)
    #expect(try store.entry(id: source.id).dream.title == "Edited during generation")
}

private let imageCatalog = Data(#"{"data":[{"id":"gpt-image-2.6-flare"}]}"#.utf8)

@MainActor
private func imagePreferences(send: @escaping OpenAIImageClient.Sender) async throws -> OpenAIImagePreferences {
    let suite = UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: suite))
    defaults.removePersistentDomain(forName: suite)
    let keys = RemoteAIPreferences.KeyStore(exists: { $0 == .openAI }, read: { $0 == .openAI ? "fixture-key" : nil },
                                            save: { _, _ in }, remove: { _ in })
    let preferences = OpenAIImagePreferences(limits: .defaults, defaults: defaults, keys: keys) { key in
        OpenAIImageClient(key: key, limits: .defaults, probeSeconds: 5, send: send)
    }
    #expect(preferences.selection == nil)
    #expect(try await preferences.refreshCatalog() == ["gpt-image-2.6-flare"])
    preferences.model = "gpt-image-2.6-flare"
    #expect(preferences.selection == nil)
    preferences.enabled = true
    return preferences
}

private func imageResponse() throws -> Data {
    let png = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNwaPgPAALDAcBv0mA2AAAAAElFTkSuQmCC"
    return try JSONSerialization.data(withJSONObject: ["data": [["b64_json": png]]])
}

private actor ImageSendProbe {
    private(set) var sends = 0
    func recordSend() { sends += 1 }
}
