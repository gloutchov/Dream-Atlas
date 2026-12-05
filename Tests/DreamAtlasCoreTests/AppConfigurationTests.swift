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

@Test func rejectsExcessiveImageAndTagLimits() {
    let images = Data(#"{"count":8,"bytes":8388608,"pixels":40000000,"longestEdge":2048,"captionCharacters":300,"jpegQuality":0.9}"#.utf8)
    #expect(throws: DecodingError.self) { try JSONDecoder().decode(ImageLimits.self, from: images) }
    let journal = Data(#"{"titleCharacters":160,"bodyBytes":262144,"tagEditsPerDream":0}"#.utf8)
    #expect(throws: DecodingError.self) { try JSONDecoder().decode(JournalLimits.self, from: journal) }
}
