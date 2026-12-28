import AppKit
@testable import DreamAtlas
@testable import DreamAtlasAI
import DreamAtlasBlog
import DreamAtlasCore
import DreamAtlasDocument
import DreamAtlasStorage
import Testing

@MainActor @Test func insertsAnAcceptedImageAtTheEditorCaretAndExportsOnlyAfterSaving() async throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: directory) }
    let sourceID: UUID
    let caption = "Accepted winter illustration"
    let archivedComment = "Private reference descriptor"
    do {
        let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
        let source = try store.save(DreamDraft(title: "The paper lake", body: "Previously saved wording."), replacing: nil)
        sourceID = source.id
        let journal = try JournalSession(store: store, limits: .defaults)
        journal.open(sourceID)
        journal.beginEditing()
        let draft = DreamDraft(title: source.dream.title, body: "A paper lake in winter.\nBeyond the shore.")
        journal.update(draft)

        let controller = StoryTextController(limits: .defaults)
        let scroll = controller.makeView(draft: draft, editable: true, label: "Story")
        let view = try #require(scroll.documentView as? NSTextView)
        view.setSelectedRange(NSRange(location: "A paper lake in winter.\n".utf16.count, length: 0))
        let caret = controller.selection.range.location
        defer { controller.changed = nil }
        controller.changed = { story, images in
            var edited = journal.draft ?? draft
            edited.richStory = story
            edited.body = story.plainText
            edited.images = images
            journal.update(edited)
        }

        let probe = ImageSendProbe()
        let response = try imageResponse()
        let preferences = try await imagePreferences { request in
            if request.httpMethod == "GET" { return (200, imageCatalog) }
            await probe.recordSend()
            let body = try #require(request.httpBody)
            #expect(body.range(of: Data("paper lake in winter".utf8)) != nil)
            #expect(body.range(of: Data("Previously saved wording".utf8)) == nil)
            #expect(body.range(of: Data(archivedComment.utf8)) != nil)
            return (200, response)
        }
        let library = store.referencePhotos(limits: .defaults, request: .defaults)
        let fixture = try imageLibraryFixture(at: directory)
        let input = try DreamImageImporter.load(from: fixture, limits: .defaults)
        let archived = try library.save(name: "Private reference name", comment: archivedComment, image: input, replacing: nil)
        let editorID = journal.editorID
        let session = ImageGenerationSession(draft: draft, imageLimits: .defaults, language: .english, images: preferences,
                                             selection: try #require(preferences.selection), library: library) {
            guard journal.editorID == editorID, journal.draft == draft else { throw JournalError.entryChanged }
        }
        session.addLibraryPhoto(archived)
        await session.send()
        session.review()
        session.back()
        await session.send()
        #expect(await probe.sends == 0)
        session.review()
        await session.send()
        #expect(await probe.sends == 1)
        #expect(journal.draft?.images.isEmpty == true)
        session.caption = caption
        #expect(session.accept { image in
            try #require(controller.insertImage(image, at: caret))
        })
        let inserted = try #require(journal.draft?.images.first)
        let runs = try #require(journal.draft?.story.runs)
        let anchor = try #require(runs.firstIndex(of: .image(inserted.id)))
        #expect(runs[..<anchor].contains { if case let .text(value, _) = $0 { return value.contains("winter") }; return false })
        #expect(runs[(anchor + 1)...].contains { if case let .text(value, _) = $0 { return value.contains("Beyond") }; return false })
        #expect(inserted.caption == caption)
        #expect(!session.accept { _ in Issue.record("An accepted image must not be inserted again") })
        controller.setPlacement(.right, of: inserted)
        #expect(journal.draft?.story.placement(of: inserted.id) == .right)
        #expect(try store.entry(id: sourceID).dream.images.isEmpty)
        journal.save()
        #expect(!journal.isEditing)
        #expect(try store.entry(id: sourceID).dream.images == [inserted])
    }

    let reopened = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
    let journal = try JournalSession(store: reopened, limits: .defaults)
    let composer = BlogComposer(journal: journal)
    composer.select(true, dreamID: sourceID)
    composer.generate(title: "Synthetic blog", language: .english)
    let deadline = ContinuousClock.now + .seconds(5)
    while composer.busy != nil && ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(10)) }
    let site = try #require(composer.site)
    let exported = try BlogExporter.write(site, inside: directory)
    let html = try #require(site.files["posts/the-paper-lake.html"]).read()
    let post = String(decoding: html, as: UTF8.self)
    #expect(post.contains(caption))
    #expect(!post.contains(archivedComment))
    #expect(!post.contains("Private reference name"))
    #expect(!site.files.keys.contains { $0.contains("reference-photos") })
    #expect(try Data(contentsOf: exported.appendingPathComponent("posts/the-paper-lake.html")) == html)
}

@MainActor @Test func rejectsAnImageWhenItsDraftOrAccountChanges() async throws {
    let draft = DreamDraft(title: "Synthetic", body: "A synthetic draft")
    let probe = ImageSendProbe()
    let target = DraftTarget()
    let response = try imageResponse()
    let preferences = try await imagePreferences { request in
        if request.httpMethod == "GET" { return (200, imageCatalog) }
        await probe.recordSend()
        await target.invalidate()
        return (200, response)
    }
    let oldSelection = try #require(preferences.selection)
    let older = ImageGenerationSession(draft: draft, imageLimits: .defaults, language: .english, images: preferences,
                                       selection: oldSelection, validateTarget: target.validate)
    older.review()
    preferences.credentialsChanged()
    await older.send()
    #expect(await probe.sends == 0)

    let current = ImageGenerationSession(draft: draft, imageLimits: .defaults, language: .english, images: preferences,
                                         selection: try #require(preferences.selection), validateTarget: target.validate)
    current.review()
    await current.send()
    #expect(await probe.sends == 1)
    #expect(!current.accept { _ in Issue.record("An image must not be inserted into a stale draft") })
}

private let imageCatalog = Data(#"{"data":[{"id":"gpt-image-2.6-flare"}]}"#.utf8)

@MainActor
private func imagePreferences(send: @escaping OpenAIImageClient.Sender) async throws -> OpenAIImagePreferences {
    let suite = UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: suite))
    defaults.removePersistentDomain(forName: suite)
    let keys = RemoteAIPreferences.KeyStore(exists: { $0 == .openAI }, read: { $0 == .openAI ? "fixture-key" : nil },
                                            save: { _, _ in }, remove: { _ in })
    let consent = CloudAIConsent(defaults: defaults)
    let preferences = OpenAIImagePreferences(limits: .defaults, defaults: defaults, keys: keys, consent: consent) { key in
        OpenAIImageClient(key: key, limits: .defaults, probeSeconds: 5, send: send)
    }
    #expect(preferences.selection == nil)
    #expect(try await preferences.refreshCatalog() == ["gpt-image-2.6-flare"])
    preferences.model = "gpt-image-2.6-flare"
    #expect(preferences.selection == nil)
    preferences.enabled = true
    #expect(preferences.selection == nil)
    consent.allowed = true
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

@MainActor
private final class DraftTarget {
    private var valid = true
    func invalidate() { valid = false }
    func validate() throws { if !valid { throw JournalError.entryChanged } }
}

@MainActor @Test func attachesOnlySelectedLibraryPhotosAlongsideOneOffPhotos() async throws {
    let directory = try imageLibraryFixtureDirectory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let library = ReferencePhotoLibrary(journalDirectory: directory, limits: .defaults, images: .defaults, request: .defaults)
    let pixel = try imageLibraryFixture(at: directory)
    let image = try DreamImageImporter.load(from: pixel, limits: .defaults)
    let selected = try library.save(name: "Private label", comment: "Selected reference", image: image, replacing: nil)
    _ = try library.save(name: "Unused title", comment: "Unused reference", image: image, replacing: nil)

    let probe = ImageSendProbe()
    let response = try imageResponse()
    let preferences = try await imagePreferences { request in
        if request.httpMethod == "GET" { return (200, imageCatalog) }
        await probe.recordSend()
        let requestBody = try #require(request.httpBody)
        let body = try #require(JSONSerialization.jsonObject(with: requestBody) as? [String: Any])
        let prompt = try #require(body["prompt"] as? String)
        #expect(prompt.contains("1. Selected reference"))
        #expect(prompt.contains("2. Single request comment"))
        #expect(!prompt.contains("Unused reference"))
        #expect(!prompt.contains("Private label"))
        #expect(!prompt.contains("Unused title"))
        #expect((body["images"] as? [[String: String]])?.count == 2)
        return (200, response)
    }
    let session = ImageGenerationSession(draft: DreamDraft(title: "Synthetic"), imageLimits: .defaults, language: .english,
                                         images: preferences, selection: try #require(preferences.selection), library: library) {}
    #expect(session.references.isEmpty)
    session.addLibraryPhoto(selected)
    session.addLibraryPhoto(selected)
    await session.addReferences([pixel])
    #expect(session.references.count == 2)
    session.references[1].comment = "Single request comment"
    session.review()
    #expect(await probe.sends == 0)
    await session.send()
    #expect(await probe.sends == 1)
    #expect(session.references.isEmpty)
    #expect(try library.photo(id: selected.id).comment == "Selected reference")
}

@MainActor @Test func replacingOrRemovingAPhotoInvalidatesReviewedConsent() async throws {
    let directory = try imageLibraryFixtureDirectory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let library = ReferencePhotoLibrary(journalDirectory: directory, limits: .defaults, images: .defaults, request: .defaults)
    let image = try DreamImageImporter.load(from: try imageLibraryFixture(at: directory), limits: .defaults)
    let selected = try library.save(name: "Toy home", comment: "First view", image: image, replacing: nil)
    let retained = try library.save(name: "Toy bridge", comment: "Still selected", image: image, replacing: nil)
    let probe = ImageSendProbe()
    let response = try imageResponse()
    let preferences = try await imagePreferences { request in
        if request.httpMethod == "GET" { return (200, imageCatalog) }
        await probe.recordSend()
        let requestBody = try #require(request.httpBody)
        let body = try #require(JSONSerialization.jsonObject(with: requestBody) as? [String: Any])
        #expect((body["images"] as? [[String: String]])?.count == 1)
        #expect((body["prompt"] as? String)?.contains("Still selected") == true)
        return (200, response)
    }
    let session = ImageGenerationSession(draft: DreamDraft(title: "Synthetic"), imageLimits: .defaults, language: .english,
                                         images: preferences, selection: try #require(preferences.selection), library: library) {}
    session.addLibraryPhoto(selected)
    session.addLibraryPhoto(retained)
    session.review()
    let replacement = try library.save(name: selected.name, comment: "New view", image: image, replacing: selected)
    await session.send()
    guard case .editing = session.phase, case .library(.changed) = session.issue else {
        Issue.record("Changing a library photo must cancel the reviewed request.")
        return
    }
    #expect(await probe.sends == 0)
    #expect(session.references.count == 1)
    session.addLibraryPhoto(replacement)
    session.review()
    let entry = try #require(library.entries().first { $0.id == replacement.id })
    try library.remove(entry)
    await session.send()
    #expect(await probe.sends == 0)
    #expect(session.references.count == 1)
    session.review()
    await session.send()
    #expect(await probe.sends == 1)
}

private func imageLibraryFixtureDirectory() throws -> URL {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
    return directory
}

private func imageLibraryFixture(at directory: URL) throws -> URL {
    let png = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNwaPgPAALDAcBv0mA2AAAAAElFTkSuQmCC"
    let url = directory.appendingPathComponent("synthetic.png")
    try #require(Data(base64Encoded: png)).write(to: url)
    return url
}
