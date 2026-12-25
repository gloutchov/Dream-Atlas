import DreamAtlasAI
import DreamAtlasCore
import Foundation
import Observation

@MainActor @Observable
final class BlogImageSession {
    enum Phase {
        case editing, reviewing(OpenAIImageRequest), generating, importing, preview(DreamImage)
    }

    private let journal: JournalSession
    private let source: DreamEntry
    private let language: InterfaceLanguage
    private let selection: OpenAIImagePreferences.Selection?
    private let images: OpenAIImagePreferences
    private(set) var phase: Phase
    private(set) var issue: ImageGenerationString?
    private(set) var isAddingReferences = false
    var prompt: String
    var references: [OpenAIImageReference] = []
    var caption = ""

    var limits: OpenAIImageLimits { images.limits }
    var storyTitle: String { source.dream.title }
    var model: String? { selection?.model }
    var isBusy: Bool {
        switch phase {
        case .importing, .generating: true
        default: isAddingReferences
        }
    }

    init(journal: JournalSession, source: DreamEntry, language: InterfaceLanguage, images: OpenAIImagePreferences,
         selection: OpenAIImagePreferences.Selection?) {
        self.journal = journal
        self.source = source
        self.language = language
        self.images = images
        self.selection = selection
        phase = selection == nil ? .importing : .editing
        let instruction = language == .italian ? "Illustra la scena di questo sogno." : "Illustrate the scene in this dream."
        let sourceText = source.dream.body.isEmpty ? source.dream.title : source.dream.body
        let prefix = "\(instruction)\n\n"
        let budget = max(0, images.limits.promptBytes - prefix.utf8.count - 2)
        prompt = prefix + String(decoding: sourceText.utf8.prefix(budget), as: UTF8.self)
    }

    func review() {
        guard case .editing = phase, !isAddingReferences, let selection else { return }
        issue = nil
        do {
            try validateSource()
            guard images.selection == selection else { throw RemoteAIError.model }
            phase = .reviewing(try OpenAIImageRequest(model: selection.model, prompt: prompt, references: references,
                                                      limits: limits, language: language))
        } catch { report(error) }
    }

    func back() {
        if case .reviewing = phase { phase = .editing; issue = nil }
    }

    func send() async {
        guard case let .reviewing(request) = phase, let selection else { return }
        issue = nil
        phase = .generating
        do {
            try validateSource()
            let client = try images.client(for: selection)
            let result = try await client.generate(request, imageLimits: journal.limits.images)
            try Task.checkCancellation()
            try validateSource()
            guard selection == images.selection else { throw RemoteAIError.model }
            references.removeAll()
            prompt = ""
            phase = .preview(result)
        } catch is CancellationError {
            phase = .editing
        } catch {
            phase = .editing
            report(error)
        }
    }

    func addReferences(_ urls: [URL]) async {
        guard case .editing = phase, !isAddingReferences, !urls.isEmpty else { return }
        issue = nil
        guard urls.count <= limits.referenceCount - references.count else {
            issue = .input(.referenceCount)
            return
        }
        isAddingReferences = true
        defer { isAddingReferences = false }
        let imageLimits = journal.limits.images
        let remainingBytes = limits.referenceBytes - references.reduce(0) { $0 + $1.data.count }
        do {
            let added = try await Self.background {
                var loaded: [OpenAIImageReference] = []
                var remaining = remainingBytes
                for url in urls {
                    try Task.checkCancellation()
                    let reference = try OpenAIImageReference.load(from: url, limits: imageLimits)
                    guard reference.data.count <= remaining else { throw OpenAIImageInputError.referenceBytes }
                    remaining -= reference.data.count
                    loaded.append(reference)
                }
                return loaded
            }
            try Task.checkCancellation()
            references.append(contentsOf: added)
        } catch is CancellationError {} catch { report(error) }
    }

    func importImage(_ url: URL) async {
        guard case .importing = phase else { return }
        let imageLimits = journal.limits.images
        do {
            let image = try await Self.background { try DreamImageImporter.load(from: url, limits: imageLimits) }
            try Task.checkCancellation()
            try validateSource()
            phase = .preview(image)
        } catch is CancellationError {
            phase = .editing
        } catch {
            phase = .editing
            report(error)
        }
    }

    func save() -> Bool {
        guard case var .preview(image) = phase else { return false }
        image.caption = caption.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try journal.appendImage(image, to: source)
            return true
        } catch {
            report(error)
            return false
        }
    }

    func reportPickerError() { issue = .journal(.imageUnreadable) }

    private func validateSource() throws {
        _ = try journal.imageAttachmentSource(id: source.id, revision: source.revision)
    }

    private func report(_ error: any Error) {
        switch error {
        case let error as OpenAIImageInputError: issue = .input(error)
        case let error as RemoteAIError: issue = .remote(error)
        case let error as JournalError: issue = .journal(error)
        default: issue = .journal(.saveFailed)
        }
    }

    private nonisolated static func background<T: Sendable>(_ operation: @escaping @Sendable () throws -> T) async throws -> T {
        let task = Task.detached(priority: .userInitiated, operation: operation)
        return try await withTaskCancellationHandler { try await task.value } onCancel: { task.cancel() }
    }
}
