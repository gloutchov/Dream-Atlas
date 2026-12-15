import DreamAtlasAI
import DreamAtlasBranding
import DreamAtlasCore
import DreamAtlasDocument
import SwiftUI

struct JournalView: View {
    private static let logo = DreamAtlasArtwork.logo.flatMap(NSImage.init(data:))

    private enum Action: Equatable {
        case newDream, open(UUID), delete, cancelEditing
    }

    let journal: JournalSession
    let language: InterfaceLanguage
    @Environment(LocalAIPreferences.self) private var localAI
    @State private var aiRequest: LocalAIReviewRequest?
    @Environment(\.locale) private var locale
    @State private var query = ""
    @State private var pendingAction: Action?
    @State private var showingBlog = false
    @State private var showingMap = false
    @State private var mapDestination: UUID?
    @State private var exporting = false
    @State private var exportedPDF: StoryPDFFile?
    @State private var pdfName = ""
    @State private var outputIssue = false

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            if journal.isEditing, let draft = journal.draft {
                let editorID = journal.editorID
                DreamEditor(draft: Binding(get: { journal.editorID == editorID ? journal.draft ?? draft : draft }, set: {
                    if journal.editorID == editorID { journal.update($0) }
                }), language: language, limits: journal.limits, hasChanges: journal.hasUnsavedChanges, issue: journal.issue)
                .id(editorID)
            } else if let entry = journal.selectedEntry {
                DreamReader(dream: entry.dream, language: language, limits: journal.limits.story, issue: journal.issue)
                    .id(journal.editorID)
            } else if let issue = journal.issue {
                ContentUnavailableView(text(InterfaceString(error: issue)), systemImage: "exclamationmark.circle")
            } else {
                ContentUnavailableView(text(.chooseDream), systemImage: "book.closed")
            }
        }
        .searchable(text: $query, placement: .sidebar, prompt: Text(text(.search)))
        .toolbar {
            if #available(macOS 26.0, *) {
                ToolbarItem(placement: .navigation) { windowTitle }
                    .sharedBackgroundVisibility(.hidden)
            } else {
                ToolbarItem(placement: .navigation) { windowTitle }
            }
            ToolbarItem(placement: .primaryAction) {
                Button(text(.newDream), systemImage: "square.and.pencil") { request(.newDream) }
                    .help(text(.newDream))
            }
            ToolbarItemGroup(placement: .automatic) {
                Button(BlogString.blog.text(in: language), systemImage: "book.pages") { showingBlog = true }
                    .help(BlogString.blog.text(in: language))
                Button(text(.map), systemImage: "point.3.connected.trianglepath.dotted") { showingMap = true }
                    .keyboardShortcut("m", modifiers: [.command, .shift])
                    .disabled(journal.entries.isEmpty)
                    .help(text(.map))
            }
            if journal.selectedEntry != nil || journal.isEditing {
                ToolbarItemGroup(placement: .automatic) {
                    if journal.selectedEntry != nil {
                        Button(text(.delete), systemImage: "trash") { request(.delete) }
                            .help(text(.delete))
                    }
                    if journal.isEditing {
                        Button(StoryString.cancelEditing.text(in: language)) { request(.cancelEditing) }
                        Button(text(.save), action: journal.save).disabled(!journal.hasUnsavedChanges)
                    } else {
                        if localAI.enabled { aiMenu }
                        Menu {
                            Button(StoryString.exportPDF.text(in: language), action: exportPDF)
                            Button(StoryString.printPost.text(in: language), action: printPost)
                        } label: {
                            Label(StoryString.output.text(in: language), systemImage: "square.and.arrow.up")
                        }
                        .help(StoryString.output.text(in: language))
                        Button(StoryString.edit.text(in: language), systemImage: "pencil", action: journal.beginEditing)
                    }
                }
            }
        }
        .replacingWindowTitle()
        .confirmationDialog(text(pendingAction == .delete ? .deleteTitle : .discardTitle),
                            isPresented: confirmationPresented, titleVisibility: .visible) {
            if let action = pendingAction {
                Button(text(action == .delete ? .delete : .discard), role: .destructive) { perform(action) }
            }
            Button(text(.cancel), role: .cancel) { pendingAction = nil }
        } message: {
            if pendingAction == .delete { Text(text(.deleteMessage)) }
        }
        .sheet(item: $aiRequest) { request in
            LocalAIReviewSheet(original: request.entry.dream.story, action: request.action,
                              scope: .savedStory, language: language) { story in
                try journal.editSuggestedStory(story, for: request.entry)
            }
        }
        .sheet(isPresented: $showingBlog) {
            BlogSheet(journal: journal, language: language)
        }
        .sheet(isPresented: $showingMap, onDismiss: openMapDestination) {
            if let origin = journal.selectedEntry?.id ?? journal.entries.first?.id {
                CorrelationMapView(graph: CorrelationGraph(entries: journal.entries), origin: origin, language: language) { id in
                    mapDestination = id
                    showingMap = false
                }
            }
        }
        .fileExporter(isPresented: $exporting, document: exportedPDF, contentTypes: [.pdf], defaultFilename: pdfName) { result in
            if case .failure = result { outputIssue = true }
            exportedPDF = nil
        } onCancellation: {
            exportedPDF = nil
        }
        .alert(text(.exportFailed), isPresented: $outputIssue) {
            Button(text(.close), role: .cancel) {}
        }
        .focusedSceneValue(\.journalActions, JournalActions(newDream: { request(.newDream) }, save: journal.save,
                                                           canSave: journal.isEditing && journal.hasUnsavedChanges,
                                                           printPost: printPost,
                                                           canPrint: journal.selectedEntry != nil && !journal.isEditing))
    }

    private var aiMenu: some View {
        Menu {
            Button(LocalAIString.proofread.text(language)) { requestAI(.correction) }
            Button(LocalAIString.reflect.text(language)) { requestAI(.reflection) }
        } label: {
            Label(localAI.provider.name, systemImage: "cpu")
        }
        .disabled(localAI.model == nil)
        .help(localAI.provider.name)
    }

    private func requestAI(_ action: DreamAssistanceAction) {
        guard localAI.enabled, localAI.model != nil, let entry = journal.selectedEntry, !journal.isEditing else { return }
        aiRequest = LocalAIReviewRequest(entry: entry, action: action)
    }

    private var windowTitle: some View {
        HStack(spacing: 6) {
            if let logo = Self.logo {
                Image(nsImage: logo)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 22, height: 22)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    .accessibilityHidden(true)
            }
            Text("Dream Atlas").font(.headline)
        }
        .fixedSize()
    }

    private var sidebar: some View {
        let visibleEntries = journal.entries.filter { $0.matches(query, locale: locale) }
        let selection = Binding(get: { journal.selectedEntry?.id }, set: { id in
            if let id, id != journal.selectedEntry?.id { request(.open(id)) }
        })
        return List(visibleEntries, selection: selection) { entry in
            VStack(alignment: .leading) {
                Text(entry.title).lineLimit(1)
                Text(DreamDay.formatted(entry.date, locale: locale))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 3)
            .tag(entry.id)
        }
        .overlay {
            if visibleEntries.isEmpty {
                ContentUnavailableView(text(journal.entries.isEmpty ? .noDreams : .noResults),
                                       systemImage: journal.entries.isEmpty ? "books.vertical" : "magnifyingglass")
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            Text(verbatim: "\(text(.journal)) (\(journal.entries.count.formatted(.number.locale(locale))))")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
        }
        .navigationSplitViewColumnWidth(min: 200, ideal: 256)
    }

    private var confirmationPresented: Binding<Bool> {
        Binding(get: { pendingAction != nil }, set: { if !$0 { pendingAction = nil } })
    }

    private func request(_ action: Action) {
        if journal.hasUnsavedChanges || action == .delete {
            pendingAction = action
        } else {
            perform(action)
        }
    }

    private func openMapDestination() {
        if let id = mapDestination, id != journal.selectedEntry?.id { request(.open(id)) }
        mapDestination = nil
    }

    private func exportPDF() {
        guard let draft = journal.selectedEntry?.dream, !journal.isEditing else { return }
        do {
            exportedPDF = StoryPDFFile(data: try StoryPrintDocument.pdf(for: draft, limits: journal.limits.story, locale: locale))
            let unsafe = CharacterSet(charactersIn: "/:").union(.controlCharacters)
            let name = draft.title.components(separatedBy: unsafe).joined(separator: "-")
            pdfName = String(name.prefix(80))
            exporting = true
        } catch {
            outputIssue = true
        }
    }

    private func printPost() {
        guard let draft = journal.selectedEntry?.dream, !journal.isEditing else { return }
        do {
            let pdf = try StoryPrintDocument.pdf(for: draft, limits: journal.limits.story, locale: locale)
            let operation = try StoryPrintDocument.printOperation(for: pdf, limits: journal.limits.story)
            if let window = NSApplication.shared.keyWindow {
                operation.runModal(for: window, delegate: nil, didRun: nil, contextInfo: nil)
            } else {
                _ = operation.run()
            }
        } catch {
            outputIssue = true
        }
    }

    private func perform(_ action: Action) {
        pendingAction = nil
        switch action {
        case .newDream: journal.newDream()
        case let .open(id): journal.open(id)
        case .delete: journal.deleteSelected()
        case .cancelEditing: journal.cancelEditing()
        }
    }

    private func text(_ string: InterfaceString) -> String { string.text(in: language) }
}

private extension View {
    @ViewBuilder
    func replacingWindowTitle() -> some View {
        if #available(macOS 15.0, *) {
            toolbar(removing: .title)
        } else {
            background(LegacyWindowTitleVisibility())
        }
    }
}

private struct LegacyWindowTitleVisibility: NSViewRepresentable {
    func makeNSView(context: Context) -> TitleVisibilityView { TitleVisibilityView() }
    func updateNSView(_ view: TitleVisibilityView, context: Context) {}

    final class TitleVisibilityView: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            window?.titleVisibility = .hidden
        }
    }
}
