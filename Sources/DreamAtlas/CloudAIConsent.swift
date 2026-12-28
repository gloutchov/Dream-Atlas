import Foundation
import Observation

@MainActor @Observable
final class CloudAIConsent {
    private static let key = "remoteAI.cloudConsent.v1"
    private let defaults: UserDefaults
    private(set) var revision = UUID()

    var allowed: Bool {
        didSet {
            guard oldValue != allowed else { return }
            defaults.set(allowed, forKey: Self.key)
            revision = UUID()
        }
    }

    init(defaults: UserDefaults) {
        self.defaults = defaults
        allowed = defaults.bool(forKey: Self.key)
    }
}
