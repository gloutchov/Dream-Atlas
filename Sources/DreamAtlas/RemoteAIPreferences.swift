import DreamAtlasAI
import DreamAtlasCore
import Foundation
import Observation

@MainActor @Observable
final class RemoteAIPreferences {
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

    struct Selection: Equatable, Sendable {
        let provider: RemoteAIProvider
        let model: String
        let workspace: String?
        fileprivate let credentialsRevision: UUID
    }

    let limits: LocalAILimits
    private let defaults: UserDefaults
    private let keys: KeyStore
    private var models: [RemoteAIProvider: String]
    private(set) var workspace: String?
    private var credentialsRevision = UUID()
    var enabled: Bool {
        didSet { defaults.set(enabled, forKey: "remoteAI.enabled") }
    }
    var provider: RemoteAIProvider {
        didSet { defaults.set(provider.rawValue, forKey: "remoteAI.provider") }
    }

    init(limits: LocalAILimits, defaults: UserDefaults = .standard, keys: KeyStore = .keychain) {
        self.limits = limits
        self.defaults = defaults
        self.keys = keys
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

    var model: String? { models[provider] }

    var configuredSelection: Selection? {
        guard let model else { return nil }
        return Selection(provider: provider, model: model, workspace: provider == .claude ? workspace : nil,
                         credentialsRevision: credentialsRevision)
    }

    var activeSelection: Selection? { enabled ? configuredSelection : nil }

    func saveConfiguration(model: String, workspace: String) throws {
        guard model.isEmpty || provider.acceptsModelID(model) else { throw RemoteAIError.model }
        if provider == .claude {
            guard workspace.isEmpty || RemoteAIProvider.acceptsIdentifier(workspace) else { throw RemoteAIError.workspace }
            self.workspace = workspace.isEmpty ? nil : workspace
            defaults.set(self.workspace, forKey: "remoteAI.claude.workspace")
        }
        models[provider] = model.isEmpty ? nil : model
        defaults.set(models[provider], forKey: Self.modelKey(for: provider))
    }

    func hasKey() throws -> Bool {
        try keys.exists(provider)
    }

    func saveKey(_ key: String) throws {
        try keys.save(provider, key)
        credentialsRevision = UUID()
    }

    func removeKey() throws {
        try keys.remove(provider)
        credentialsRevision = UUID()
    }

    func client(for selection: Selection, requiresOptIn: Bool) throws -> RemoteAIClient {
        guard selection == (requiresOptIn ? activeSelection : configuredSelection) else { throw RemoteAIError.model }
        let key: String?
        do { key = try keys.read(selection.provider) }
        catch LocalAIError.credential { throw RemoteAIError.credential }
        catch { throw RemoteAIError.keychain }
        guard let key else { throw RemoteAIError.credential }
        return RemoteAIClient(provider: selection.provider, key: key, workspace: selection.workspace, limits: limits)
    }

    private static func modelKey(for provider: RemoteAIProvider) -> String { "remoteAI.\(provider.rawValue).model" }
}
