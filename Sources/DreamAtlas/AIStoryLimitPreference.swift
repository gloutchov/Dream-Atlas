import DreamAtlasCore
import Foundation
import Observation

@MainActor @Observable
final class AIStoryLimitPreference {
    private let defaults: UserDefaults
    private let key: String
    private let defaultBytes: Int
    private(set) var bytes: Int

    init(route: String, defaultBytes: Int, defaults: UserDefaults) {
        self.defaults = defaults
        self.defaultBytes = defaultBytes
        key = "\(route).storyBytes"
        if let stored = defaults.object(forKey: key) as? Int, LocalAILimits.storyByteRange.contains(stored) {
            bytes = stored
        } else {
            bytes = defaultBytes
        }
    }

    func save(_ value: Int) {
        guard LocalAILimits.storyByteRange.contains(value) else { return }
        bytes = value
        defaults.set(value, forKey: key)
    }

    func reset() {
        defaults.removeObject(forKey: key)
        bytes = defaultBytes
    }
}
