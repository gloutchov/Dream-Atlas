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
    @Environment(\.locale) private var locale
    @AppStorage(BlogTitlePreference.key) private var blogTitle = ""
    @State private var composer: BlogComposer
    @State private var homeRequest = 0
    @State private var editionToPublish: EditionToPublish?
    @State private var showingPagesSetup = false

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
                    composer.generate(title: BlogTitlePreference.resolved(blogTitle, language: language), language: language)
                }
                    .disabled(!composer.hasSelection || composer.busy != nil)
            }
            .padding(16)
            .disabled(composer.busy != nil)

            Divider()
            HStack(spacing: 0) {
                selection
                    .frame(minWidth: 250, idealWidth: 300, maxWidth: 320)
                    .disabled(composer.busy != nil)
                Divider()
                preview
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .disabled(composer.busy != nil)
            }
            Divider()
            footer.padding(16)
        }
        .frame(minWidth: 760, idealWidth: 960, minHeight: 540, idealHeight: 640)
        .interactiveDismissDisabled(composer.busy != nil)
        .sheet(item: $editionToPublish) { edition in
            BlogPagesView(site: edition.site, destination: edition.destination, language: language,
                          timeout: pagesPreferences.timeout)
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
        VStack(alignment: .leading, spacing: 8) {
            Text(text(.savedDreams)).font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text(text(journal.entries.isEmpty ? .noDreams : .selectionHelp))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Toggle(text(.selectAll), sources: journal.entries.map { dreamBinding($0.id) }, isOn: \.self)
                .toggleStyle(.checkbox)
                .disabled(journal.entries.isEmpty)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(journal.entries) { dream in
                        dreamToggle(dream).padding(.vertical, 10)
                        Divider()
                    }
                }
            }
        }
        .padding(16)
    }

    private func dreamBinding(_ id: UUID) -> Binding<Bool> {
        Binding(get: { composer.includes(id) }, set: { composer.select($0, dreamID: id) })
    }

    private func dreamToggle(_ dream: DreamSummary) -> some View {
        Toggle(isOn: dreamBinding(dream.id)) {
            VStack(alignment: .leading, spacing: 2) {
                Text(dream.title)
                Text(DreamDay.formatted(dream.date, locale: locale))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .toggleStyle(.checkbox)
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
            .disabled(composer.site == nil || composer.busy != nil)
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
