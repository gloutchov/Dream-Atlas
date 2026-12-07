import DreamAtlasCore
@testable import DreamAtlasPages
import Foundation
import Testing

@MainActor
@Test func persistsOnlyTheConfirmedDestination() throws {
    let suite = "org.dreamatlas.tests.\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }

    let preferences = PagesPreferences(timeout: 20, defaults: defaults)
    #expect(preferences.destination == nil)
    let repository = try #require(PagesRepository(owner: "example-owner", repository: "Synthetic-Site"))
    let destination = try #require(PagesDestination(repository: repository, repositoryID: 42))
    try preferences.save(destination, token: "")
    #expect(PagesPreferences(timeout: 20, defaults: defaults).destination == destination)

    let other = try #require(PagesDestination(repository: repository, repositoryID: 43))
    #expect(throws: PagesError.credential) { try preferences.save(other, token: "invalid-token-format") }
    #expect(preferences.destination == destination)
    #expect(PagesPreferences(timeout: 20, defaults: defaults).destination == destination)
}
