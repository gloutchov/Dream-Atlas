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
            return (200, response)
        }
        let editorID = journal.editorID
        let session = ImageGenerationSession(draft: draft, imageLimits: .defaults, language: .english, images: preferences,
                                             selection: try #require(preferences.selection)) {
            guard journal.editorID == editorID, journal.draft == draft else { throw JournalError.entryChanged }
        }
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
    #expect(String(decoding: html, as: UTF8.self).contains(caption))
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

@MainActor
private final class DraftTarget {
    private var valid = true
    func invalidate() { valid = false }
    func validate() throws { if !valid { throw JournalError.entryChanged } }
}
