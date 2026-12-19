@testable import DreamAtlas
import DreamAtlasAI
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
    try preferences.saveConfiguration(model: "gpt-fixture", workspace: "")
    #expect(preferences.configuredSelection?.model == "gpt-fixture")
    #expect(preferences.activeSelection == nil)
    preferences.enabled = true
    let openAI = try #require(preferences.activeSelection)
    preferences.provider = .claude
    try preferences.saveConfiguration(model: "claude-fixture", workspace: "wrkspc_fixture")
    #expect(preferences.activeSelection?.workspace == "wrkspc_fixture")
    #expect(throws: RemoteAIError.model) { try preferences.client(for: openAI, requiresOptIn: true) }
    preferences.provider = .openAI
    #expect(preferences.activeSelection?.model == "gpt-fixture")
    #expect(preferences.activeSelection?.workspace == nil)
    preferences.enabled = false
    #expect(throws: RemoteAIError.model) { try preferences.client(for: openAI, requiresOptIn: true) }
    let reloaded = RemoteAIPreferences(limits: .defaults, defaults: defaults)
    #expect(reloaded.activeSelection == nil)
    reloaded.provider = .claude
    #expect(reloaded.configuredSelection?.model == "claude-fixture")
    #expect(reloaded.configuredSelection?.workspace == "wrkspc_fixture")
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
    preferences.enabled = true
    try preferences.saveConfiguration(model: "gpt-fixture", workspace: "")
    try preferences.saveKey("openai-fixture")
    let beforeReplacement = try #require(preferences.activeSelection)
    try preferences.saveKey("openai-replacement")
    #expect(throws: RemoteAIError.model) { try preferences.client(for: beforeReplacement, requiresOptIn: true) }
    #expect(reads.isEmpty)

    preferences.provider = .gemini
    try preferences.saveConfiguration(model: "gemini-fixture", workspace: "")
    #expect(try !preferences.hasKey())
    try preferences.saveKey("gemini-secret-fixture")
    let gemini = try #require(preferences.activeSelection)
    _ = try preferences.client(for: gemini, requiresOptIn: true)
    #expect(reads == [.gemini])
    try preferences.removeKey()
    #expect(throws: RemoteAIError.model) { try preferences.client(for: gemini, requiresOptIn: true) }
    #expect(saved == [.openAI: "openai-replacement"])
    #expect(!String(describing: defaults.persistentDomain(forName: suite)).contains("openai-replacement"))
}
