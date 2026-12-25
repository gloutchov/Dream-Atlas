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

@Test func validatesOptionalBlogLimits() throws {
    let existing = Data(#"{"titleCharacters":160,"bodyBytes":262144}"#.utf8)
    let legacy = Data(#"{"titleCharacters":160,"bodyBytes":262144,"blog":{"postCount":12,"siteBytes":4096}}"#.utf8)
    let options = Data(#"{"titleCharacters":160,"bodyBytes":262144,"blog":{"desktopImageEdge":1800,"mobileImageEdge":640,"webpQuality":80,"jpegQuality":0.85,"diskReserveBytes":4096}}"#.utf8)
    let invalid = Data(#"{"titleCharacters":160,"bodyBytes":262144,"blog":{"desktopImageEdge":1000,"mobileImageEdge":1001}}"#.utf8)
    let decoder = JSONDecoder()
    #expect(try decoder.decode(JournalLimits.self, from: existing).blog == .defaults)
    let limits = try decoder.decode(JournalLimits.self, from: options)
    #expect(try decoder.decode(JournalLimits.self, from: legacy).blog == .defaults)
    #expect(limits.blog.desktopImageEdge == 1800 && limits.blog.mobileImageEdge == 640)
    #expect(limits.blog.webpQuality == 80 && limits.blog.jpegQuality == 0.85 && limits.blog.diskReserveBytes == 4096)
    #expect(throws: DecodingError.self) { try decoder.decode(JournalLimits.self, from: invalid) }
}

@Test func validatesPagesTimeoutWithoutBundledRepositorySettings() throws {
    let legacy = Data(#"{"language":"system","appearance":"system","pagesDestination":{"owner":"example-owner"}}"#.utf8)
    let invalid = Data(#"{"language":"system","appearance":"system","pagesRequestTimeoutSeconds":0}"#.utf8)
    let decoder = JSONDecoder()
    #expect(try decoder.decode(AppConfiguration.self, from: legacy).pagesRequestTimeoutSeconds == 20)
    #expect(throws: DecodingError.self) { try decoder.decode(AppConfiguration.self, from: invalid) }
}

@Test func roundTripsValidatedLocalPagesDestination() throws {
    let repository = try #require(PagesRepository(owner: "example-owner", repository: "Dreams"))
    let destination = try #require(PagesDestination(repository: repository, repositoryID: 42))
    let stored = try JSONEncoder().encode(destination)
    #expect(try JSONDecoder().decode(PagesDestination.self, from: stored) == destination)
    #expect(PagesDestination(repository: repository, repositoryID: 0) == nil)
}

@Test func preservesLegacyOllamaSettingsAndValidatesProviderPorts() throws {
    let legacy = Data(#"{"language":"system","appearance":"system","ollama":{"port":11437,"generationSeconds":90}}"#.utf8)
    let migrated = try JSONDecoder().decode(AppConfiguration.self, from: legacy).localAI
    #expect(migrated.port(for: .ollama) == 11437)
    #expect(migrated.port(for: .lmStudio) == 1234)
    #expect(migrated.port(for: .strata) == 8791)
    #expect(migrated.generationSeconds == 90)
    let options = Data(#"{"language":"system","appearance":"system","localAI":{"lmStudioPort":1235,"unslothPort":8889,"colibriPort":8001}}"#.utf8)
    let configured = try JSONDecoder().decode(AppConfiguration.self, from: options).localAI
    #expect(configured.port(for: .lmStudio) == 1235)
    #expect(configured.port(for: .unsloth) == 8889)
    #expect(configured.port(for: .colibri) == 8001)
    let invalid = Data(#"{"language":"system","appearance":"system","localAI":{"colibriPort":65536}}"#.utf8)
    #expect(throws: DecodingError.self) { try JSONDecoder().decode(AppConfiguration.self, from: invalid) }
}

@Test func validatesOptionalOpenAIImageConfiguration() throws {
    let decoder = JSONDecoder()
    let baseline = Data(#"{"language":"system","appearance":"system"}"#.utf8)
    #expect(try decoder.decode(AppConfiguration.self, from: baseline).openAIImages == .defaults)
    let options = #"{"referenceCount":2,"referenceBytes":1024,"promptBytes":1000,"commentBytes":200,"responseBytes":4096,"timeoutSeconds":60,"size":"1024x1024","quality":"low"}"#
    let limits = try decoder.decode(OpenAIImageLimits.self, from: Data(options.utf8))
    #expect(limits.referenceCount == 2 && limits.referenceBytes == 1024 && limits.quality == "low")
    let invalid = options.replacingOccurrences(of: "\"promptBytes\":1000", with: "\"promptBytes\":0")
    #expect(throws: DecodingError.self) { try decoder.decode(OpenAIImageLimits.self, from: Data(invalid.utf8)) }
}

@Test func validatesOptionalReferencePhotoLibraryConfiguration() throws {
    let decoder = JSONDecoder()
    let legacy = Data(#"{"language":"system","appearance":"system"}"#.utf8)
    #expect(try decoder.decode(AppConfiguration.self, from: legacy).referencePhotos == .defaults)
    let valid = Data(#"{"language":"system","appearance":"system","referencePhotos":{"count":12,"bytes":5242880,"nameCharacters":60}}"#.utf8)
    let limits = try decoder.decode(AppConfiguration.self, from: valid).referencePhotos
    #expect(limits.count == 12 && limits.bytes == 5242880 && limits.nameCharacters == 60)
    let invalid = Data(#"{"language":"system","appearance":"system","referencePhotos":{"count":0,"bytes":5242880,"nameCharacters":60}}"#.utf8)
    #expect(throws: DecodingError.self) { try decoder.decode(AppConfiguration.self, from: invalid) }
}
