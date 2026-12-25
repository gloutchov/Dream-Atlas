import Foundation

public enum LanguagePreference: String, Codable, Sendable {
    case system, italian, english

    public func resolved(using systemLanguages: [String] = Locale.preferredLanguages) -> InterfaceLanguage {
        switch self {
        case .italian: .italian
        case .english: .english
        case .system:
            systemLanguages.first.map(Locale.init(identifier:))?.language.languageCode?.identifier == "it"
                ? .italian : .english
        }
    }
}

public enum InterfaceLanguage: String, Sendable {
    case italian = "it"
    case english = "en"
}

public enum AppearancePreference: String, Codable, Sendable {
    case system, light, dark
}

public struct AppConfiguration: Decodable, Equatable, Sendable {
    public let language: LanguagePreference
    public let appearance: AppearancePreference
    public let journalLimits: JournalLimits
    public let pagesRequestTimeoutSeconds: Int
    package let localAI: LocalAILimits
    package let assistant: AssistantLimits
    package let openAIImages: OpenAIImageLimits
    package let referencePhotos: ReferencePhotoLimits

    public static let defaults = Self(language: .system, appearance: .system, journalLimits: .defaults,
                                      pagesRequestTimeoutSeconds: 20, localAI: .defaults, assistant: .defaults,
                                      openAIImages: .defaults, referencePhotos: .defaults)

    private enum CodingKeys: String, CodingKey {
        case language, appearance, journalLimits, pagesRequestTimeoutSeconds, localAI, ollama, assistant, openAIImages, referencePhotos
    }

    public init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        language = try fields.decode(LanguagePreference.self, forKey: .language)
        appearance = try fields.decode(AppearancePreference.self, forKey: .appearance)
        journalLimits = try fields.decodeIfPresent(JournalLimits.self, forKey: .journalLimits) ?? .defaults
        let timeout = try fields.decodeIfPresent(Int.self, forKey: .pagesRequestTimeoutSeconds)
            ?? Self.defaults.pagesRequestTimeoutSeconds
        guard (5...60).contains(timeout) else {
            throw DecodingError.dataCorruptedError(forKey: .pagesRequestTimeoutSeconds, in: fields,
                                                  debugDescription: "Invalid Pages request timeout")
        }
        pagesRequestTimeoutSeconds = timeout
        localAI = try fields.decodeIfPresent(LocalAILimits.self, forKey: .localAI)
            ?? fields.decodeIfPresent(LocalAILimits.self, forKey: .ollama) ?? .defaults
        assistant = try fields.decodeIfPresent(AssistantLimits.self, forKey: .assistant) ?? .defaults
        openAIImages = try fields.decodeIfPresent(OpenAIImageLimits.self, forKey: .openAIImages) ?? .defaults
        referencePhotos = try fields.decodeIfPresent(ReferencePhotoLimits.self, forKey: .referencePhotos) ?? .defaults
    }

    private init(language: LanguagePreference, appearance: AppearancePreference, journalLimits: JournalLimits,
                 pagesRequestTimeoutSeconds: Int, localAI: LocalAILimits, assistant: AssistantLimits,
                 openAIImages: OpenAIImageLimits, referencePhotos: ReferencePhotoLimits) {
        self.language = language
        self.appearance = appearance
        self.journalLimits = journalLimits
        self.pagesRequestTimeoutSeconds = pagesRequestTimeoutSeconds
        self.localAI = localAI
        self.assistant = assistant
        self.openAIImages = openAIImages
        self.referencePhotos = referencePhotos
    }

    public static func load(from url: URL) throws -> Self {
        try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
    }
}
