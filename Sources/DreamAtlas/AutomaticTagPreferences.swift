import Foundation
import Observation

@MainActor @Observable
final class AutomaticTagPreferences {
    private let defaults: UserDefaults

    var enabled: Bool {
        didSet { defaults.set(enabled, forKey: "automaticTags.enabled") }
    }

    var route: AssistantRoute {
        didSet { defaults.set(route.rawValue, forKey: "automaticTags.route") }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        enabled = defaults.bool(forKey: "automaticTags.enabled")
        route = defaults.string(forKey: "automaticTags.route").flatMap(AssistantRoute.init(rawValue:)) ?? .local
    }
}
