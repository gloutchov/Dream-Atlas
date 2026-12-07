import DreamAtlasAI
import DreamAtlasCore
import Foundation
import Observation

@MainActor @Observable
final class OllamaPreferences {
    private static let enabledKey = "ollama.enabled"
    private static let portKey = "ollama.port"
    private static let modelKey = "ollama.model"

    let limits: OllamaLimits
    private let defaults: UserDefaults

    var enabled: Bool {
        didSet { defaults.set(enabled, forKey: Self.enabledKey) }
    }
    private(set) var port: Int
    var model: String? {
        didSet { defaults.set(model, forKey: Self.modelKey) }
    }

    init(limits: OllamaLimits, defaults: UserDefaults = .standard) {
        self.limits = limits
        self.defaults = defaults
        enabled = defaults.bool(forKey: Self.enabledKey)
        let storedPort = defaults.integer(forKey: Self.portKey)
        port = OllamaLimits.validPort(storedPort) ? storedPort : limits.port
        if let storedModel = defaults.string(forKey: Self.modelKey), OllamaClient.validModelName(storedModel) {
            model = storedModel
        }
    }

    func savePort(_ value: Int, availableModels: [String]) {
        guard OllamaLimits.validPort(value) else { return }
        if port != value || model.map(availableModels.contains) == false { model = nil }
        port = value
        defaults.set(value, forKey: Self.portKey)
    }
}
