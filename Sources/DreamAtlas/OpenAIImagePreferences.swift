import DreamAtlasAI
import DreamAtlasCore
import Foundation
import Observation

@MainActor @Observable
final class OpenAIImagePreferences {
    struct Selection: Equatable, Sendable {
        let model: String
        fileprivate let revision: UUID
        fileprivate let consentRevision: UUID
    }

    let limits: OpenAIImageLimits
    private let defaults: UserDefaults
    private let keys: RemoteAIPreferences.KeyStore
    private let consent: CloudAIConsent
    private let makeClient: (String) -> OpenAIImageClient
    private var catalog: [String]?
    private var revision = UUID()
    private var storedModel: String?

    var enabled: Bool {
        didSet {
            guard oldValue != enabled else { return }
            defaults.set(enabled, forKey: "openAIImages.enabled")
            revision = UUID()
        }
    }

    var model: String? {
        get { storedModel }
        set {
            guard storedModel != newValue, newValue.map(availableModels.contains) != false else { return }
            storedModel = newValue
            defaults.set(newValue, forKey: "openAIImages.model")
            revision = UUID()
        }
    }

    var availableModels: [String] { catalog ?? storedModel.map { [$0] } ?? [] }
    var selection: Selection? {
        guard enabled, consent.allowed, let model else { return nil }
        return Selection(model: model, revision: revision, consentRevision: consent.revision)
    }

    init(limits: OpenAIImageLimits, defaults: UserDefaults, keys: RemoteAIPreferences.KeyStore, consent: CloudAIConsent,
         makeClient: @escaping (String) -> OpenAIImageClient) {
        self.limits = limits
        self.defaults = defaults
        self.keys = keys
        self.consent = consent
        self.makeClient = makeClient
        enabled = defaults.bool(forKey: "openAIImages.enabled")
        if let model = defaults.string(forKey: "openAIImages.model"), OpenAIImageClient.supports(model) {
            storedModel = model
        }
    }

    func credentialsChanged() {
        catalog = nil
        revision = UUID()
    }

    func hasKey() throws -> Bool {
        do { return try keys.exists(.openAI) }
        catch LocalAIError.credential { throw RemoteAIError.credential }
        catch { throw RemoteAIError.keychain }
    }

    func refreshCatalog() async throws -> [String] {
        let expected = revision
        let models = try await client().availableModels()
        try Task.checkCancellation()
        guard expected == revision else { throw CancellationError() }
        catalog = models
        if let model, !models.contains(model) { self.model = nil }
        return models
    }

    func client(for selection: Selection) throws -> OpenAIImageClient {
        guard selection == self.selection else { throw RemoteAIError.model }
        return try client()
    }

    private func client() throws -> OpenAIImageClient {
        let key: String?
        do { key = try keys.read(.openAI) }
        catch LocalAIError.credential { throw RemoteAIError.credential }
        catch { throw RemoteAIError.keychain }
        guard let key else { throw RemoteAIError.credential }
        return makeClient(key)
    }
}
