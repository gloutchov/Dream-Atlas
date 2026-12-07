import DreamAtlasCore
import Foundation
import Observation

@MainActor @Observable
package final class PagesPreferences {
    private static let key = "pages.destination"
    private let defaults: UserDefaults
    package let timeout: Int
    package private(set) var destination: PagesDestination?

    package init(timeout: Int, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.timeout = timeout
        if let data = defaults.data(forKey: Self.key) {
            destination = try? JSONDecoder().decode(PagesDestination.self, from: data)
        }
    }

    package func save(_ destination: PagesDestination, token: String) throws {
        let data = try JSONEncoder().encode(destination)
        if !token.isEmpty {
            try credentials(for: destination).save(token)
        }
        defaults.set(data, forKey: Self.key)
        self.destination = destination
    }

    package func credentials(for destination: PagesDestination) -> PagesCredentials {
        PagesCredentials(destination: destination, bundleIdentifier: Bundle.main.bundleIdentifier)
    }
}
