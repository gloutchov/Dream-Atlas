import DreamAtlasAI
import DreamAtlasCore
import Foundation
import Observation

@MainActor @Observable
final class RemoteAIPreferences {
    typealias ClientFactory = (Connection, String, LocalAILimits) -> RemoteAIClient

    struct KeyStore {
        var exists: (RemoteAIProvider) throws -> Bool
        var read: (RemoteAIProvider) throws -> String?
        var save: (RemoteAIProvider, String) throws -> Void
        var remove: (RemoteAIProvider) throws -> Void

        static var keychain: Self {
            Self(exists: { try AICredentials(slot: .remote($0)).exists() },
                 read: { try AICredentials(slot: .remote($0)).read() },
                 save: { try AICredentials(slot: .remote($0)).save($1) },
                 remove: { try AICredentials(slot: .remote($0)).remove() })
        }
    }

    struct Connection: Equatable, Sendable {
        let provider: RemoteAIProvider
        let workspace: String?
        fileprivate let credentialsRevision: UUID
    }

    struct Selection: Equatable, Sendable {
        fileprivate let connection: Connection
        fileprivate let consentRevision: UUID
        let model: String
        var provider: RemoteAIProvider { connection.provider }
    }

    let images: OpenAIImagePreferences
    let cloudConsent: CloudAIConsent
    let storyLimit: AIStoryLimitPreference
    private let configuredLimits: LocalAILimits
    var limits: LocalAILimits { configuredLimits.applying(storyBytes: storyLimit.bytes) }
    private let defaults: UserDefaults
    private let keys: KeyStore
    private let makeClient: ClientFactory
    private var catalogs: [RemoteAIProvider: [String]] = [:]
    private var models: [RemoteAIProvider: String]
    private(set) var workspace: String?
    private var credentialsRevision = UUID()
    var enabled: Bool {
        didSet { defaults.set(enabled, forKey: "remoteAI.enabled") }
    }
    var provider: RemoteAIProvider {
        didSet { defaults.set(provider.rawValue, forKey: "remoteAI.provider") }
    }

    init(limits: LocalAILimits, imageLimits: OpenAIImageLimits = .defaults, defaults: UserDefaults = .standard, keys: KeyStore = .keychain,
         makeClient: @escaping ClientFactory = { connection, key, limits in
             RemoteAIClient(provider: connection.provider, key: key, workspace: connection.workspace, limits: limits)
         }) {
        let cloudConsent = CloudAIConsent(defaults: defaults)
        self.cloudConsent = cloudConsent
        images = OpenAIImagePreferences(limits: imageLimits, defaults: defaults, keys: keys, consent: cloudConsent) { key in
            OpenAIImageClient(key: key, limits: imageLimits, probeSeconds: limits.probeSeconds)
        }
        configuredLimits = limits
        storyLimit = AIStoryLimitPreference(route: "remoteAI", defaultBytes: limits.storyBytes, defaults: defaults)
        self.defaults = defaults
        self.keys = keys
        self.makeClient = makeClient
        enabled = defaults.bool(forKey: "remoteAI.enabled")
        provider = defaults.string(forKey: "remoteAI.provider").flatMap(RemoteAIProvider.init(rawValue:)) ?? .openAI
        models = Dictionary(uniqueKeysWithValues: RemoteAIProvider.allCases.compactMap { provider in
            guard let model = defaults.string(forKey: Self.modelKey(for: provider)), provider.acceptsModelID(model) else { return nil }
            return (provider, model)
        })
        workspace = defaults.string(forKey: "remoteAI.claude.workspace").flatMap {
            RemoteAIProvider.acceptsIdentifier($0) ? $0 : nil
        }
    }

    var model: String? {
        get { models[provider] }
        set {
            guard newValue != model, newValue.map(provider.acceptsModelID) != false else { return }
            models[provider] = newValue
            defaults.set(newValue, forKey: Self.modelKey(for: provider))
        }
    }

    var availableModels: [String] { catalogs[provider] ?? model.map { [$0] } ?? [] }

    var connection: Connection {
        Connection(provider: provider, workspace: provider == .claude ? workspace : nil,
                   credentialsRevision: credentialsRevision)
    }

    var activeSelection: Selection? {
        guard enabled, cloudConsent.allowed, let model else { return nil }
        return Selection(connection: connection, consentRevision: cloudConsent.revision, model: model)
    }

    func saveWorkspace(_ value: String) throws {
        guard provider == .claude else { return }
        guard value.isEmpty || RemoteAIProvider.acceptsIdentifier(value) else { throw RemoteAIError.workspace }
        let updated = value.isEmpty ? nil : value
        guard updated != workspace else { return }
        workspace = updated
        defaults.set(workspace, forKey: "remoteAI.claude.workspace")
        invalidateCatalog()
    }

    func refreshCatalog(for expected: Connection) async throws -> [String] {
        guard expected == connection else { throw CancellationError() }
        let models = try await client(for: expected).availableModels()
        try Task.checkCancellation()
        guard expected == connection else { throw CancellationError() }
        catalogs[provider] = models
        if let model, !models.contains(model) { self.model = nil }
        return models
    }

    func hasKey() throws -> Bool {
        try keys.exists(provider)
    }

    func saveKey(_ key: String) throws {
        try keys.save(provider, key)
        invalidateCatalog()
    }

    func removeKey() throws {
        try keys.remove(provider)
        invalidateCatalog()
    }

    func client(for selection: Selection) throws -> RemoteAIClient {
        guard selection == activeSelection else { throw RemoteAIError.model }
        return try client(for: selection.connection)
    }

    private func client(for connection: Connection) throws -> RemoteAIClient {
        let key: String?
        do { key = try keys.read(connection.provider) }
        catch LocalAIError.credential { throw RemoteAIError.credential }
        catch { throw RemoteAIError.keychain }
        guard let key else { throw RemoteAIError.credential }
        return makeClient(connection, key, limits)
    }

    private func invalidateCatalog() {
        catalogs[provider] = nil
        credentialsRevision = UUID()
        if provider == .openAI { images.credentialsChanged() }
    }

    private static func modelKey(for provider: RemoteAIProvider) -> String { "remoteAI.\(provider.rawValue).model" }
}
