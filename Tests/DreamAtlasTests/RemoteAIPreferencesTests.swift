@testable import DreamAtlas
@testable import DreamAtlasAI
import Foundation
import Testing

@MainActor @Test func aRemoteProfileNeedsOptInAndRemembersEachModelSeparately() throws {
    let suite = "DreamAtlasTests.RemoteAI.\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    defaults.set(true, forKey: "localAI.enabled")
    let preferences = RemoteAIPreferences(limits: .defaults, defaults: defaults)
    #expect(!preferences.enabled)
    #expect(preferences.activeSelection == nil)
    preferences.model = "gpt-fixture"
    #expect(preferences.model == "gpt-fixture")
    #expect(preferences.activeSelection == nil)
    preferences.enabled = true
    #expect(preferences.activeSelection == nil)
    preferences.cloudConsent.allowed = true
    let openAI = try #require(preferences.activeSelection)
    preferences.provider = .claude
    preferences.model = "claude-fixture"
    try preferences.saveWorkspace("wrkspc_fixture")
    #expect(preferences.connection.workspace == "wrkspc_fixture")
    #expect(throws: RemoteAIError.model) { try preferences.client(for: openAI) }
    preferences.provider = .openAI
    #expect(preferences.activeSelection?.model == "gpt-fixture")
    #expect(preferences.connection.workspace == nil)
    preferences.cloudConsent.allowed = false
    #expect(preferences.activeSelection == nil)
    preferences.cloudConsent.allowed = true
    #expect(throws: RemoteAIError.model) { try preferences.client(for: openAI) }
    preferences.enabled = false
    #expect(throws: RemoteAIError.model) { try preferences.client(for: openAI) }
    let reloaded = RemoteAIPreferences(limits: .defaults, defaults: defaults)
    #expect(reloaded.cloudConsent.allowed)
    #expect(reloaded.activeSelection == nil)
    reloaded.provider = .claude
    #expect(reloaded.model == "claude-fixture")
    #expect(reloaded.connection.workspace == "wrkspc_fixture")
}

@MainActor @Test func replacingOrRemovingAKeyInvalidatesPendingConsentAndKeepsProviderSlotsSeparate() throws {
    let suite = "DreamAtlasTests.RemoteAI.\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    var saved = [RemoteAIProvider: String]()
    var reads = [RemoteAIProvider]()
    let keys = RemoteAIPreferences.KeyStore(exists: { saved[$0] != nil }, read: { reads.append($0); return saved[$0] },
                                           save: { saved[$0] = $1 }, remove: { saved[$0] = nil })
    let preferences = RemoteAIPreferences(limits: .defaults, defaults: defaults, keys: keys)
    preferences.cloudConsent.allowed = true
    preferences.enabled = true
    preferences.model = "gpt-fixture"
    try preferences.saveKey("openai-fixture")
    let beforeReplacement = try #require(preferences.activeSelection)
    try preferences.saveKey("openai-replacement")
    #expect(throws: RemoteAIError.model) { try preferences.client(for: beforeReplacement) }
    #expect(reads.isEmpty)

    preferences.provider = .gemini
    preferences.model = "gemini-fixture"
    #expect(try !preferences.hasKey())
    try preferences.saveKey("gemini-secret-fixture")
    let gemini = try #require(preferences.activeSelection)
    _ = try preferences.client(for: gemini)
    #expect(reads == [.gemini])
    try preferences.removeKey()
    #expect(throws: RemoteAIError.model) { try preferences.client(for: gemini) }
    #expect(saved == [.openAI: "openai-replacement"])
    #expect(!String(describing: defaults.persistentDomain(forName: suite)).contains("openai-replacement"))
}

@MainActor @Test func loadsModelsWithOnlyAKeyAndEnablesRemoteWithoutLocalAI() async throws {
    let suite = "DreamAtlasTests.RemoteAI.\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    var saved = [RemoteAIProvider: String]()
    let keys = RemoteAIPreferences.KeyStore(exists: { saved[$0] != nil }, read: { saved[$0] },
                                           save: { saved[$0] = $1 }, remove: { saved[$0] = nil })
    let preferences = RemoteAIPreferences(limits: .defaults, defaults: defaults, keys: keys) { connection, key, limits in
        RemoteAIClient(provider: connection.provider, key: key, workspace: connection.workspace, limits: limits) { request in
            #expect(request.httpMethod == "GET")
            #expect(request.httpBody == nil)
            #expect(request.url?.host == "api.openai.com")
            return (200, Data(#"{"data":[{"id":"gpt-6-luna"},{"id":"gpt-6.2-sol"}]}"#.utf8))
        }
    }
    let local = LocalAIPreferences(limits: .defaults, defaults: defaults)
    #expect(!local.enabled)
    #expect(!preferences.enabled)
    #expect(preferences.model == nil)
    try preferences.saveKey("openai-fixture")
    let models = try await preferences.refreshCatalog(for: preferences.connection)
    #expect(preferences.availableModels == models)
    #expect(preferences.activeSelection == nil)
    preferences.model = models.last
    preferences.enabled = true
    preferences.cloudConsent.allowed = true
    let selection = try #require(preferences.activeSelection)
    #expect(selection.model == "gpt-6.2-sol")
    #expect(selection.provider == .openAI)
    #expect(!local.enabled)
    _ = try preferences.client(for: selection)

    let oldConnection = preferences.connection
    preferences.provider = .gemini
    #expect(preferences.availableModels.isEmpty)
    await #expect(throws: CancellationError.self) {
        try await preferences.refreshCatalog(for: oldConnection)
    }
    preferences.provider = .openAI
    #expect(preferences.availableModels == models)
}
