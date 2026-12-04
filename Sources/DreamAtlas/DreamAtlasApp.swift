import DreamAtlasCore
import OSLog
import SwiftUI

@main
struct DreamAtlasApp: App {
    @AppStorage private var language: LanguagePreference
    @AppStorage private var appearance: AppearancePreference

    init() {
        let configuration: AppConfiguration
        if let url = Bundle.main.url(forResource: "app.config", withExtension: "json"),
           let loaded = try? AppConfiguration.load(from: url) {
            configuration = loaded
        } else {
            Logger(subsystem: "it.glaucosilvestri.dreamatlas", category: "configuration")
                .notice("Using bundled configuration defaults")
            configuration = .defaults
        }
        _language = AppStorage(wrappedValue: configuration.language, "language")
        _appearance = AppStorage(wrappedValue: configuration.appearance, "appearance")
    }

    private var colorScheme: ColorScheme? {
        switch appearance {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    var body: some Scene {
        Window("Dream Atlas", id: "journal") {
            ContentUnavailableView(InterfaceString.journal.text(in: language.resolved()), systemImage: "book.closed")
                .preferredColorScheme(colorScheme)
        }
        Settings {
            PreferencesView(languagePreference: $language, appearance: $appearance)
                .preferredColorScheme(colorScheme)
        }
    }
}
