import AppKit
import DreamAtlasBlog
import DreamAtlasCore
import DreamAtlasPages
import SwiftUI

struct BlogSheet: View {
    let journal: JournalSession
    let language: InterfaceLanguage
    @Environment(PagesPreferences.self) private var pagesPreferences
    @Environment(\.dismiss) private var dismiss
    @Environment(BlogPublicationHistory.self) private var history
    @AppStorage(BlogTitlePreference.key) private var blogTitle = ""
    @State private var composer: BlogComposer
    @State private var homeRequest = 0
    @State private var editionToPublish: EditionToPublish?
    @State private var showingPagesSetup = false
    @State private var includeArchive = false
    @State private var pastPublication: PastPublication?
    @State private var checkHistory: PagesDestination?
    @State private var historyFeedback: BlogString?

    private struct PastPublication: Identifiable {
        let id = UUID()
        let destination: PagesDestination
        let dreamID: UUID?
    }

    private var records: [UUID: BlogPublicationHistory.Record] {
        history.records(for: pagesPreferences.destination)
    }

    private var archivedEntries: [BlogArchiveEntry] {
        composer.archiveEntries(records: records, before: BlogPublicationHistory.currentYear)
    }

    private struct EditionToPublish: Identifiable {
        let id = UUID()
        let site: BlogSite
        let destination: PagesDestination
    }

    init(journal: JournalSession, language: InterfaceLanguage) {
        self.journal = journal
        self.language = language
        _composer = State(initialValue: BlogComposer(journal: journal))
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 16) {
                Text(text(.blog)).font(.title2.bold())
                Spacer()
                HStack(spacing: 8) {
                    Text(text(.siteTitle))
                    BlogTitleField(title: $blogTitle, language: language)
                        .labelsHidden()
                }
                .frame(maxWidth: 360)
                Button(text(.preview)) {
                    composer.generate(title: BlogTitlePreference.resolved(blogTitle, language: language),
                                      language: language, archive: includeArchive ? archivedEntries : [])
                }
                    .disabled(!composer.hasSelection || composer.busy != nil || checkHistory != nil)
            }
            .padding(16)
            .disabled(composer.busy != nil)

            Divider()
            HStack(spacing: 0) {
                selection
                    .frame(minWidth: 250, idealWidth: 300, maxWidth: 320)
                    .disabled(composer.busy != nil || checkHistory != nil)
                Divider()
                preview
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .disabled(composer.busy != nil)
            }
            Divider()
            footer.padding(16)
        }
        .frame(minWidth: 760, idealWidth: 960, minHeight: 540, idealHeight: 640)
        .interactiveDismissDisabled(composer.busy != nil || checkHistory != nil)
        .sheet(item: $editionToPublish) { edition in
            BlogPagesView(site: edition.site, destination: edition.destination, language: language,
                          timeout: pagesPreferences.timeout, history: history)
        }
        .sheet(isPresented: $showingPagesSetup) {
            VStack(alignment: .leading, spacing: 0) {
                Text(BlogPagesString.configure.text(in: language)).font(.title2.bold()).padding()
                PagesSettingsView(language: language)
                HStack {
                    Spacer()
                    Button(BlogPagesString.close.text(in: language)) { showingPagesSetup = false }
                        .keyboardShortcut(.cancelAction)
                }.padding()
            }
            .frame(width: 560, height: 500)
        }
        .sheet(item: $pastPublication) { item in
            BlogPastPublicationView(dreams: journal.entries, initialID: item.dreamID,
                                    records: history.records(for: item.destination), destination: item.destination, language: language) { post, year in
                try history.recordLegacy(post, year: year, for: item.destination)
            }
        }
        .onChange(of: includeArchive) { _, _ in composer.invalidate() }
        .onChange(of: records) { _, _ in
            composer.cancel()
            composer.invalidate()
        }
        .onChange(of: pagesPreferences.destination) { _, _ in
            checkHistory = nil
            historyFeedback = nil
            includeArchive = false
            composer.cancel()
            composer.invalidate()
        }
        .task(id: checkHistory) {
            if let destination = checkHistory { await refreshHistory(destination) }
        }
        .onChange(of: blogTitle) { _, _ in
            composer.cancel()
            composer.invalidate()
        }
        .onChange(of: language) { _, _ in
            composer.cancel()
            composer.invalidate()
        }
        .onDisappear {
            composer.cancel()
            composer.invalidate()
        }
    }

    private var selection: some View {
        VStack(alignment: .leading, spacing: 10) {
            BlogSelectionView(dreams: journal.entries, records: records, composer: composer, language: language,
                              registerPublication: registerAction)
            Divider()
            Toggle(text(.archive), isOn: $includeArchive)
                .toggleStyle(.checkbox)
                .disabled(archivedEntries.isEmpty && !includeArchive)
            if let destination = pagesPreferences.destination {
                Button(text(.registerPublication)) { openRegistration(destination, dreamID: nil) }
                    .disabled(journal.entries.isEmpty || !history.available)
                if !history.pending(for: destination).isEmpty {
                    Button(text(.refreshHistory)) {
                        historyFeedback = nil
                        checkHistory = destination
                    }
                }
            }
            if !history.available || historyFeedback != nil {
                Text(text(historyFeedback ?? .historyFailed))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
    }

    private var registerAction: ((DreamSummary) -> Void)? {
        guard let destination = pagesPreferences.destination, history.available else { return nil }
        return { dream in openRegistration(destination, dreamID: dream.id) }
    }

    private func openRegistration(_ destination: PagesDestination, dreamID: UUID?) {
        pastPublication = PastPublication(destination: destination, dreamID: dreamID)
    }

    private func refreshHistory(_ destination: PagesDestination) async {
        defer { if !Task.isCancelled { checkHistory = nil } }
        do {
            let token = try pagesPreferences.credentials(for: destination).read()
            let publisher = PagesPublisher(destination: destination, token: token, timeout: pagesPreferences.timeout)
            let builds = try await publisher.recentPublicationBuilds()
            try Task.checkCancellation()
            for entry in history.pending(for: destination) {
                if let build = builds[entry.id] {
                    try history.resolve(commit: entry.id, build: build, for: destination)
                }
            }
            if !history.pending(for: destination).isEmpty { historyFeedback = .historyWaiting }
        } catch is CancellationError {} catch {
            if !Task.isCancelled { historyFeedback = .historyFailed }
        }
    }

    private var preview: some View {
        Group {
            if let site = composer.site {
                VStack(spacing: 0) {
                    HStack {
                        Button(text(.home), systemImage: "house") { homeRequest += 1 }
                        Spacer()
                    }
                    .padding(8)
                    Divider()
                    BlogPreview(site: site, homeRequest: homeRequest, language: language)
                        .id(composer.previewID)
                }
            } else if checkHistory != nil {
                ProgressView(BlogPagesString.checkingBuild.text(in: language))
            } else if let busy = composer.busy {
                ProgressView(text(busy))
            } else {
                ContentUnavailableView(text(.previewPrompt), systemImage: "doc.richtext")
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 10) {
            if let issue = composer.issue {
                Label(text(issue), systemImage: "exclamationmark.circle").foregroundStyle(.red)
            } else if composer.busy == .exporting {
                Text(text(.exporting)).foregroundStyle(.secondary)
            } else if let folder = composer.exportedFolder {
                Text(text(.saved)).foregroundStyle(.secondary)
                Button(text(.reveal)) { NSWorkspace.shared.activateFileViewerSelecting([folder]) }
            }
            Spacer()
            if composer.canCancel {
                Button(text(.stop), action: composer.cancel).keyboardShortcut(.cancelAction)
            } else {
                Button(text(.close)) { dismiss() }.keyboardShortcut(.cancelAction)
                    .disabled(composer.busy != nil)
            }
            Group {
                Button(text(.export), action: { composer.export(language: language) })
                    .buttonStyle(.borderedProminent)
                Button(BlogPagesString.start.text(in: language), action: requestPublication)
            }
            .disabled(composer.site == nil || composer.busy != nil || checkHistory != nil)
        }
    }

    private func requestPublication() {
        guard let site = composer.site else { return }
        if let limit = PagesEditionLimits.github.exceeded(by: site) {
            composer.reportPagesLimit(limit)
            return
        }
        guard let destination = pagesPreferences.destination,
              (try? pagesPreferences.credentials(for: destination).exists()) == true else {
            showingPagesSetup = true
            return
        }
        editionToPublish = EditionToPublish(site: site, destination: destination)
    }

    private func text(_ string: BlogString) -> String { string.text(in: language) }
}
