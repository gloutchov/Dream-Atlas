import DreamAtlasAI
import DreamAtlasCore
import Foundation
import Observation

@MainActor @Observable
final class LocalAIPreferences {
    private struct Profile {
        var port: Int
        var model: String?
    }

    let storyLimit: AIStoryLimitPreference
    private let configuredLimits: LocalAILimits
    private var generationOverrides: [LocalAIProvider: LocalAIGenerationOptions] = [:]
    var generation: LocalAIGenerationOptions {
        (generationOverrides[provider] ?? configuredLimits.generation).forProvider(provider)
    }
    var limits: LocalAILimits { configuredLimits.applying(storyBytes: storyLimit.bytes, generation: generation) }
    private let defaults: UserDefaults
    private var profiles: [LocalAIProvider: Profile]
    var enabled: Bool {
        didSet { defaults.set(enabled, forKey: "localAI.enabled") }
    }
    var provider: LocalAIProvider {
        didSet { defaults.set(provider.rawValue, forKey: "localAI.provider") }
    }

    var port: Int { profile.port }
    var model: String? {
        get { profile.model }
        set {
            guard newValue != model, newValue.map(provider.acceptsModelID) != false else { return }
            profiles[provider] = Profile(port: port, model: newValue)
            defaults.set(newValue, forKey: Self.modelKey(for: provider))
        }
    }

    private var profile: Profile { profiles[provider] ?? Profile(port: configuredLimits.port(for: provider)) }

    init(limits: LocalAILimits, defaults: UserDefaults = .standard) {
        configuredLimits = limits
        storyLimit = AIStoryLimitPreference(route: "localAI", defaultBytes: limits.storyBytes, defaults: defaults)
        self.defaults = defaults
        enabled = (defaults.object(forKey: "localAI.enabled") as? Bool) ?? defaults.bool(forKey: "ollama.enabled")
        provider = defaults.string(forKey: "localAI.provider").flatMap(LocalAIProvider.init(rawValue:)) ?? .ollama
        profiles = Dictionary(uniqueKeysWithValues: LocalAIProvider.allCases.map { provider in
            let storedPort = defaults.integer(forKey: Self.portKey(for: provider))
            let port = LocalAILimits.validPort(storedPort) ? storedPort : limits.port(for: provider)
            let saved = defaults.string(forKey: Self.modelKey(for: provider))
            let model = saved.flatMap { provider.acceptsModelID($0) ? $0 : nil }
            return (provider, Profile(port: port, model: model))
        })
        generationOverrides = Dictionary(uniqueKeysWithValues: LocalAIProvider.allCases.compactMap { provider in
            guard let data = defaults.data(forKey: Self.generationKey(for: provider)),
                  let options = try? JSONDecoder().decode(LocalAIGenerationOptions.self, from: data),
                  options.isValid else { return nil }
            return (provider, options.forProvider(provider))
        })
    }

    func saveGeneration(_ options: LocalAIGenerationOptions) {
        let options = options.forProvider(provider)
        guard options.isValid, let encoded = try? JSONEncoder().encode(options) else { return }
        generationOverrides[provider] = options
        defaults.set(encoded, forKey: Self.generationKey(for: provider))
    }

    func resetGeneration() {
        generationOverrides.removeValue(forKey: provider)
        defaults.removeObject(forKey: Self.generationKey(for: provider))
    }

    private static func generationKey(for provider: LocalAIProvider) -> String {
        "localAI.\(provider.rawValue).generation"
    }

    func savePort(_ value: Int, availableModels: [String]) {
        guard LocalAILimits.validPort(value) else { return }
        if port != value || model.map(availableModels.contains) == false { model = nil }
        profiles[provider] = Profile(port: value, model: model)
        defaults.set(value, forKey: Self.portKey(for: provider))
    }

    func client(port: Int) throws -> any LocalAIModelClient {
        guard LocalAILimits.validPort(port) else { throw LocalAIError.unavailable }
        let credential = provider.supportsCredentials ? try AICredentials(slot: .local(provider, port: port)).read() : nil
        return LocalAIClient.make(provider: provider, port: port, limits: limits, credential: credential)
    }

    private static func portKey(for provider: LocalAIProvider) -> String {
        provider == .ollama ? "ollama.port" : "localAI.\(provider.rawValue).port"
    }

    private static func modelKey(for provider: LocalAIProvider) -> String {
        provider == .ollama ? "ollama.model" : "localAI.\(provider.rawValue).model"
    }
}
