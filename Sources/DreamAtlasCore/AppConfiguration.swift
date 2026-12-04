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

    public static let defaults = Self(language: .system, appearance: .system)

    public static func load(from url: URL) throws -> Self {
        try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
    }
}
