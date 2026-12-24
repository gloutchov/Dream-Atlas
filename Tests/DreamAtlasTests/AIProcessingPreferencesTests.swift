@testable import DreamAtlas
import DreamAtlasCore
import Foundation
import Testing

@MainActor @Test func savesAndResetsIndependentAITextLimits() throws {
    let suite = "DreamAtlasTests.AIProcessing.\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let bundled = LocalAILimits.defaults.applying(storyBytes: 7_000)
    let local = LocalAIPreferences(limits: bundled, defaults: defaults)
    let remote = RemoteAIPreferences(limits: bundled, defaults: defaults)

    local.storyLimit.save(12_000)
    remote.storyLimit.save(20_000)
    local.storyLimit.save(LocalAILimits.storyByteRange.upperBound + 1)
    #expect(local.limits.storyBytes == 12_000)
    #expect(remote.limits.storyBytes == 20_000)

    let reopenedLocal = LocalAIPreferences(limits: bundled, defaults: defaults)
    let reopenedRemote = RemoteAIPreferences(limits: bundled, defaults: defaults)
    #expect(reopenedLocal.limits.storyBytes == 12_000)
    #expect(reopenedRemote.limits.storyBytes == 20_000)

    reopenedLocal.storyLimit.reset()
    #expect(reopenedLocal.limits.storyBytes == 7_000)
    #expect(reopenedRemote.limits.storyBytes == 20_000)
    defaults.set("bad", forKey: "remoteAI.storyBytes")
    #expect(RemoteAIPreferences(limits: bundled, defaults: defaults).limits.storyBytes == 7_000)
}

@MainActor @Test func generationOverridesPersistOnlyForTheConfiguredLocalProvider() throws {
    let suite = "DreamAtlasTests.AIGeneration.\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let preferences = LocalAIPreferences(limits: .defaults, defaults: defaults)
    let options = LocalAIGenerationOptions(temperature: 0.4, contextTokens: 8_192,
                                          outputTokens: 3_000, timeoutSeconds: 180)
    preferences.saveGeneration(options)
    preferences.provider = .lmStudio
    #expect(preferences.generation == LocalAILimits.defaults.generation)
    preferences.saveGeneration(options)
    #expect(preferences.generation.contextTokens == nil)
    #expect(preferences.generation.temperature == 0.4)
    preferences.provider = .ollama
    #expect(preferences.generation == options)

    let reopened = LocalAIPreferences(limits: .defaults, defaults: defaults)
    #expect(reopened.limits.generation == options)
    let invalid = LocalAIGenerationOptions(temperature: 12, contextTokens: 8_192,
                                         outputTokens: 3_000, timeoutSeconds: 180)
    reopened.saveGeneration(invalid)
    #expect(reopened.limits.generation == options)
    reopened.resetGeneration()
    #expect(reopened.limits.generation == LocalAILimits.defaults.generation)
    reopened.provider = .lmStudio
    #expect(reopened.limits.outputTokens == 3_000)
    #expect(RemoteAIPreferences(limits: .defaults, defaults: defaults).limits.outputTokens == 2_048)
}
