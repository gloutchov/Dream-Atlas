import DreamAtlasAI
import DreamAtlasCore
import Foundation
import Observation

@MainActor @Observable
final class ImageGenerationSession {
    enum Phase {
        case editing, reviewing(OpenAIImageRequest), generating, preview(DreamImage)
    }

    private let imageLimits: ImageLimits
    private let validateTarget: () throws -> Void
    private let language: InterfaceLanguage
    private let selection: OpenAIImagePreferences.Selection
    private let images: OpenAIImagePreferences
    private(set) var phase: Phase = .editing
    private(set) var issue: ImageGenerationString?
    private(set) var isAddingReferences = false
    var prompt: String
    var references: [OpenAIImageReference] = []
    var caption = ""

    var limits: OpenAIImageLimits { images.limits }
    var isBusy: Bool {
        switch phase {
        case .generating: true
        default: isAddingReferences
        }
    }

    init(draft: DreamDraft, imageLimits: ImageLimits, language: InterfaceLanguage, images: OpenAIImagePreferences,
         selection: OpenAIImagePreferences.Selection, validateTarget: @escaping () throws -> Void) {
        self.imageLimits = imageLimits
        self.validateTarget = validateTarget
        self.language = language
        self.images = images
        self.selection = selection
        let instruction = language == .italian ? "Illustra la scena di questo sogno." : "Illustrate the scene in this dream."
        let sourceText = draft.body.isEmpty ? draft.title : draft.body
        let prefix = "\(instruction)\n\n"
        let budget = max(0, images.limits.promptBytes - prefix.utf8.count - 2)
        prompt = prefix + String(decoding: sourceText.utf8.prefix(budget), as: UTF8.self)
    }

    func review() {
        guard case .editing = phase, !isAddingReferences else { return }
        issue = nil
        do {
            try validateTarget()
            guard images.selection == selection else { throw RemoteAIError.model }
            phase = .reviewing(try OpenAIImageRequest(model: selection.model, prompt: prompt, references: references,
                                                      limits: limits, language: language))
        } catch { report(error) }
    }

    func back() {
        if case .reviewing = phase { phase = .editing; issue = nil }
    }

    func send() async {
        guard case let .reviewing(request) = phase else { return }
        issue = nil
        phase = .generating
        do {
            try validateTarget()
            let client = try images.client(for: selection)
            let result = try await client.generate(request, imageLimits: imageLimits)
            try Task.checkCancellation()
            try validateTarget()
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
        let imageLimits = self.imageLimits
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

    func accept(using insert: (DreamImage) throws -> Void) -> Bool {
        guard case var .preview(image) = phase else { return false }
        image.caption = caption.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try validateTarget()
            try image.validate(limits: imageLimits)
            try insert(image)
            phase = .editing
            return true
        } catch {
            report(error)
            return false
        }
    }

    func reportPickerError() { issue = .journal(.imageUnreadable) }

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
