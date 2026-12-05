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
    public let pagesDestination: PagesDestination?

    public static let defaults = Self(language: .system, appearance: .system, journalLimits: .defaults, pagesDestination: nil)

    private enum CodingKeys: String, CodingKey {
        case language, appearance, journalLimits, pagesDestination
    }

    public init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        language = try fields.decode(LanguagePreference.self, forKey: .language)
        appearance = try fields.decode(AppearancePreference.self, forKey: .appearance)
        journalLimits = try fields.decodeIfPresent(JournalLimits.self, forKey: .journalLimits) ?? .defaults
        pagesDestination = try fields.decodeIfPresent(PagesDestination.self, forKey: .pagesDestination)
    }

    private init(language: LanguagePreference, appearance: AppearancePreference, journalLimits: JournalLimits,
                 pagesDestination: PagesDestination?) {
        self.language = language
        self.appearance = appearance
        self.journalLimits = journalLimits
        self.pagesDestination = pagesDestination
    }

    public static func load(from url: URL) throws -> Self {
        try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
    }
}
