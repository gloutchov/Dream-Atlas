import DreamAtlasCore
import DreamAtlasPages
import DreamAtlasStorage
import OSLog
import SwiftUI

@main
struct DreamAtlasApp: App {
    @AppStorage private var language: LanguagePreference
    @AppStorage private var appearance: AppearancePreference
    @State private var journal: JournalSession?
    @State private var assistantWorkspace: JournalAssistantWorkspace?
    @State private var blogPublicationHistory: BlogPublicationHistory?
    @State private var referencePhotos: ReferencePhotoLibrary?
    @State private var automaticTagPreferences = AutomaticTagPreferences()
    @State private var automaticTags: AutomaticDreamTags?
    @State private var archiveIssue: JournalError?
    @State private var database = JournalDatabaseSettings()
    @State private var openingArchive = false
    @State private var relocationWarning = false
    private let limits: JournalLimits
    private let assistantLimits: AssistantLimits
    private let referencePhotoLimits: ReferencePhotoLimits
    private let imageRequestLimits: OpenAIImageLimits
    @State private var pagesPreferences: PagesPreferences
    @State private var aiPreferences: LocalAIPreferences
    @State private var remoteAIPreferences: RemoteAIPreferences

    init() {
        let configuration: AppConfiguration
        if let url = Bundle.main.url(forResource: "app.config", withExtension: "json"),
           let loaded = try? AppConfiguration.load(from: url) {
            configuration = loaded
        } else {
            Logger(subsystem: "org.dreamatlas.app", category: "configuration")
                .notice("Using bundled configuration defaults")
            configuration = .defaults
        }
        _language = AppStorage(wrappedValue: configuration.language, "language")
        _appearance = AppStorage(wrappedValue: configuration.appearance, "appearance")
        limits = configuration.journalLimits
        assistantLimits = configuration.assistant
        referencePhotoLimits = configuration.referencePhotos
        imageRequestLimits = configuration.openAIImages
        _pagesPreferences = State(initialValue: PagesPreferences(timeout: configuration.pagesRequestTimeoutSeconds))
        _aiPreferences = State(initialValue: LocalAIPreferences(limits: configuration.localAI))
        _remoteAIPreferences = State(initialValue: RemoteAIPreferences(limits: configuration.localAI, imageLimits: configuration.openAIImages))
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
                .environment(pagesPreferences)
                .environment(aiPreferences)
                .environment(remoteAIPreferences)
                .environment(\.locale, Locale(identifier: language.resolved().rawValue))
                .preferredColorScheme(colorScheme)
                .task {
                    if journal == nil && archiveIssue == nil { await openJournal() }
                }
                .alert(JournalDatabaseString.relocationFailed.text(language.resolved()), isPresented: $relocationWarning) {
                    Button(JournalDatabaseString.ok.text(language.resolved()), role: .cancel) {}
                }
        }
        .commands { JournalCommands(language: language.resolved()) }
        Settings {
            PreferencesView(languagePreference: $language, appearance: $appearance, referencePhotos: referencePhotos)
                .environment(pagesPreferences)
                .environment(aiPreferences)
                .environment(remoteAIPreferences)
                .environment(automaticTagPreferences)
                .environment(database)
                .preferredColorScheme(colorScheme)
        }
    }

    @ViewBuilder
    private func journalContent(_ language: InterfaceLanguage) -> some View {
        if let journal, let blogPublicationHistory, let assistantWorkspace, let automaticTags {
            JournalView(journal: journal, assistant: assistantWorkspace, automaticTags: automaticTags, language: language)
                .environment(blogPublicationHistory)
                .environment(\.referencePhotoLibrary, referencePhotos)
        } else if let archiveIssue {
            ContentUnavailableView {
                Label(InterfaceString(error: archiveIssue).text(in: language), systemImage: "externaldrive.badge.exclamationmark")
            } actions: {
                Button(InterfaceString.retry.text(in: language)) { Task { await openJournal() } }
                    .disabled(openingArchive)
            }
        } else {
            ProgressView(database.operation == .relocating
                         ? JournalDatabaseString.relocating.text(language)
                         : InterfaceString.openingArchive.text(in: language))
        }
    }

    private func openJournal() async {
        guard !openingArchive else { return }
        openingArchive = true
        defer { openingArchive = false }
        do {
            let applicationSupport = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                                 appropriateFor: nil, create: true)
            let store = try await database.open(applicationSupport: applicationSupport, limits: limits)
            let session = try JournalSession(store: store, limits: limits)
            assistantWorkspace = JournalAssistantWorkspace(journal: session, wikiFolder: store.wikiFolder,
                                                          limits: assistantLimits)
            automaticTags = AutomaticDreamTags(journal: session, preferences: automaticTagPreferences,
                                               local: aiPreferences, remote: remoteAIPreferences)
            referencePhotos = store.referencePhotos(limits: referencePhotoLimits, request: imageRequestLimits)
            journal = session
            blogPublicationHistory = BlogPublicationHistory(file: store.publicationHistoryFile)
            archiveIssue = nil
            relocationWarning = database.relocationFailed
        } catch {
            archiveIssue = (error as? JournalError) ?? .archiveUnavailable
        }
    }
}

private struct ReferencePhotoLibraryKey: EnvironmentKey {
    static let defaultValue: ReferencePhotoLibrary? = nil
}

extension EnvironmentValues {
    var referencePhotoLibrary: ReferencePhotoLibrary? {
        get { self[ReferencePhotoLibraryKey.self] }
        set { self[ReferencePhotoLibraryKey.self] = newValue }
    }
}
