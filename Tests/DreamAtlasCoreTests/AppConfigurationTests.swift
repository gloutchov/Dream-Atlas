import DreamAtlasCore
import Foundation
import Testing

@Test func resolvesItalianFromRegionalSystemLocale() {
    #expect(LanguagePreference.system.resolved(using: ["it-CH", "en-GB"]) == .italian)
}

@Test func usesEnglishForOtherPrimaryLanguages() {
    #expect(LanguagePreference.system.resolved(using: ["de-CH", "it-IT"]) == .english)
    #expect(LanguagePreference.system.resolved(using: []) == .english)
}

@Test func appliesExplicitLanguageOverride() {
    #expect(LanguagePreference.italian.resolved(using: ["en-GB"]) == .italian)
    #expect(LanguagePreference.english.resolved(using: ["it-IT"]) == .english)
}

@Test func acceptsSupportedConfiguration() throws {
    let data = Data(#"{"language":"italian","appearance":"dark"}"#.utf8)
    let configuration = try JSONDecoder().decode(AppConfiguration.self, from: data)
    #expect(configuration.language == .italian)
    #expect(configuration.appearance == .dark)
    #expect(configuration.journalLimits == .defaults)
}

@Test func rejectsUnboundedJournalConfiguration() {
    let data = Data(#"{"language":"system","appearance":"system","journalLimits":{"titleCharacters":0,"bodyBytes":9000000}}"#.utf8)
    #expect(throws: DecodingError.self) {
        try JSONDecoder().decode(AppConfiguration.self, from: data)
    }
}

@Test func rejectsUnknownConfigurationValues() {
    let data = Data(#"{"language":"automatic","appearance":"dark"}"#.utf8)
    #expect(throws: DecodingError.self) {
        try JSONDecoder().decode(AppConfiguration.self, from: data)
    }
}
