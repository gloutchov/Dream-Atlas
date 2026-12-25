import DreamAtlasAI
import DreamAtlasCore
import DreamAtlasStorage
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
    private let library: ReferencePhotoLibrary?
    private var librarySources: [UUID: ReferencePhoto] = [:]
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
         selection: OpenAIImagePreferences.Selection, library: ReferencePhotoLibrary? = nil,
         validateTarget: @escaping () throws -> Void) {
        self.imageLimits = imageLimits
        self.validateTarget = validateTarget
        self.language = language
        self.images = images
        self.selection = selection
        self.library = library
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
            try validateLibrarySources()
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
            try validateLibrarySources()
            let client = try images.client(for: selection)
            let result = try await client.generate(request, imageLimits: imageLimits)
            try Task.checkCancellation()
            try validateTarget()
            guard selection == images.selection else { throw RemoteAIError.model }
            references.removeAll()
            librarySources.removeAll()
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

    func libraryName(for requestID: UUID) -> String? { librarySources[requestID]?.name }

    func containsLibraryPhoto(_ id: UUID) -> Bool { librarySources.values.contains { $0.id == id } }

    func addLibraryPhoto(_ photo: ReferencePhoto) {
        guard case .editing = phase, !isAddingReferences, !containsLibraryPhoto(photo.id) else { return }
        issue = nil
        do {
            guard references.count < limits.referenceCount else { throw OpenAIImageInputError.referenceCount }
            guard let library, (try? library.photo(id: photo.id)) == photo else { throw ReferencePhotoLibraryError.changed }
            let image = try DreamImageImporter.convert(photo.data, limits: library.imageLimits)
            guard references.reduce(image.data.count, { $0 + $1.data.count }) <= limits.referenceBytes else {
                throw OpenAIImageInputError.referenceBytes
            }
            var reference = OpenAIImageReference(image: image)
            reference.comment = photo.comment
            librarySources[reference.id] = photo
            references.append(reference)
        } catch { report(error) }
    }

    func removeReference(_ id: UUID) {
        references.removeAll { $0.id == id }
        librarySources.removeValue(forKey: id)
    }

    private func validateLibrarySources() throws {
        guard let library else { return }
        let stale = librarySources.filter { (try? library.photo(id: $0.value.id)) != $0.value }
        guard stale.isEmpty else {
            for id in stale.keys { removeReference(id) }
            throw ReferencePhotoLibraryError.changed
        }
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
        case let error as ReferencePhotoLibraryError: issue = .library(error)
        case let error as JournalError: issue = .journal(error)
        default: issue = .journal(.saveFailed)
        }
    }

    private nonisolated static func background<T: Sendable>(_ operation: @escaping @Sendable () throws -> T) async throws -> T {
        let task = Task.detached(priority: .userInitiated, operation: operation)
        return try await withTaskCancellationHandler { try await task.value } onCancel: { task.cancel() }
    }
}
