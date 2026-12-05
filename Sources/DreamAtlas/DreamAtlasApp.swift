import DreamAtlasCore
import DreamAtlasStorage
import OSLog
import SwiftUI

@main
struct DreamAtlasApp: App {
    @AppStorage private var language: LanguagePreference
    @AppStorage private var appearance: AppearancePreference
    @State private var journal: JournalSession?
    @State private var archiveIssue: JournalError?
    private let limits: JournalLimits
    private let pagesDestination: PagesDestination?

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
        limits = configuration.journalLimits
        pagesDestination = configuration.pagesDestination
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
            journalContent(language.resolved())
                .environment(\.locale, Locale(identifier: language.resolved().rawValue))
                .preferredColorScheme(colorScheme)
                .task {
                    if journal == nil && archiveIssue == nil { openJournal() }
                }
        }
        .commands { JournalCommands(language: language.resolved()) }
        Settings {
            PreferencesView(languagePreference: $language, appearance: $appearance)
                .preferredColorScheme(colorScheme)
        }
    }

    @ViewBuilder
    private func journalContent(_ language: InterfaceLanguage) -> some View {
        if let journal {
            JournalView(journal: journal, language: language, pagesDestination: pagesDestination)
        } else if let archiveIssue {
            ContentUnavailableView {
                Label(InterfaceString(error: archiveIssue).text(in: language), systemImage: "externaldrive.badge.exclamationmark")
            } actions: {
                Button(InterfaceString.retry.text(in: language), action: openJournal)
            }
        } else {
            ProgressView(InterfaceString.openingArchive.text(in: language))
        }
    }

    private func openJournal() {
        do {
            let applicationSupport = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                                 appropriateFor: nil, create: true)
            let store = try SwiftDataDreamStore(applicationSupport: applicationSupport, limits: limits)
            journal = try JournalSession(store: store, limits: limits)
            archiveIssue = nil
        } catch {
            archiveIssue = (error as? JournalError) ?? .archiveUnavailable
        }
    }
}
