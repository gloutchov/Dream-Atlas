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

    private enum Pane: Hashable { case journal, interpretations }

    let journal: JournalSession
    let language: InterfaceLanguage
    @Environment(LocalAIPreferences.self) private var localAI
    @Environment(RemoteAIPreferences.self) private var remoteAI
    @State private var pane: Pane = .journal
    @State private var interpretationID: UUID?
    @State private var interpretationDreamFilter: UUID?
    @State private var interpretationQuery = ""
    @State private var aiRequest: AIReviewRequest?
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

    private var selectedInterpretation: DreamInterpretation? {
        journal.interpretations.first { $0.id == interpretationID }
    }

    private var mapTitle: String {
        pane == .journal ? text(.map) : InterpretationString.map.text(language)
    }

    var body: some View {
        NavigationSplitView {
            Group {
                if pane == .journal { sidebar }
                else { interpretationsSidebar }
            }
            .safeAreaInset(edge: .top, spacing: 0) { panePicker }
        } detail: {
            if pane == .interpretations {
                interpretationDetail
            } else if journal.isEditing, let draft = journal.draft {
                let editorID = journal.editorID
                DreamEditor(draft: Binding(get: { journal.editorID == editorID ? journal.draft ?? draft : draft }, set: {
                    if journal.editorID == editorID { journal.update($0) }
                }), language: language, limits: journal.limits, hasChanges: journal.hasUnsavedChanges, issue: journal.issue)
                .id(editorID)
            } else if let entry = journal.selectedEntry {
                VStack(spacing: 0) {
                    let linked = journal.interpretations.filter { $0.dreamID == entry.id }
                    if let first = linked.first {
                        Button(InterpretationString.linked(linked.count).text(language), systemImage: "text.bubble") {
                            showInterpretation(first, filterToDream: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 8)
                    }
                    DreamReader(dream: entry.dream, language: language, limits: journal.limits.story, issue: journal.issue)
                        .id(journal.editorID)
                }
            } else if let issue = journal.issue {
                ContentUnavailableView(text(InterfaceString(error: issue)), systemImage: "exclamationmark.circle")
            } else {
                ContentUnavailableView(text(.chooseDream), systemImage: "book.closed")
            }
        }
        .searchable(text: pane == .journal ? $query : $interpretationQuery, placement: .sidebar,
                    prompt: Text(pane == .journal ? text(.search) : InterpretationString.search.text(language)))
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
                Button(mapTitle, systemImage: "point.3.connected.trianglepath.dotted") { showingMap = true }
                    .keyboardShortcut("m", modifiers: [.command, .shift])
                    .disabled(pane == .journal ? journal.entries.isEmpty : journal.interpretations.isEmpty)
                    .help(mapTitle)
            }
            if pane == .journal && (journal.selectedEntry != nil || journal.isEditing) {
                ToolbarItemGroup(placement: .automatic) {
                    if journal.selectedEntry != nil {
                        Button(text(.delete), systemImage: "trash") { request(.delete) }
                            .help(text(.delete))
                    }
                    if journal.isEditing {
                        Button(StoryString.cancelEditing.text(in: language)) { request(.cancelEditing) }
                        Button(text(.save), action: journal.save).disabled(!journal.hasUnsavedChanges)
                    } else {
                        if localAI.enabled || remoteAI.enabled { aiMenu }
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
            if pendingAction == .delete {
                let hasInterpretations = journal.interpretationLoadFailed
                    || journal.interpretations.contains { $0.dreamID == journal.selectedEntry?.id }
                Text(text(.deleteMessage) + (hasInterpretations ? " " + InterpretationString.deleteWarning.text(language) : ""))
            }
        }
        .sheet(item: $aiRequest) { request in
            AIReviewSheet(original: request.entry.dream.story, action: request.action,
                              scope: .savedStory, language: language, saveInterpretation: { content in
                let saved = try journal.saveInterpretation(content, for: request.entry)
                showInterpretation(saved, filterToDream: true)
            }) { story in
                try journal.editSuggestedStory(story, for: request.entry)
            }
        }
        .sheet(isPresented: $showingBlog) {
            BlogSheet(journal: journal, language: language)
        }
        .sheet(isPresented: $showingMap, onDismiss: openMapDestination) {
            if pane == .interpretations, let origin = selectedInterpretation?.id ?? journal.interpretations.first?.id {
                let titles = Dictionary(uniqueKeysWithValues: journal.entries.map { ($0.id, $0.title) })
                let entries = journal.interpretations.compactMap { item in
                    titles[item.dreamID].map { item.graphNode(title: $0) }
                }
                CorrelationMapView(graph: CorrelationGraph(entries: entries), origin: origin,
                                   language: language, interpretations: true) { id in
                    mapDestination = id
                    showingMap = false
                }
            } else if let origin = journal.selectedEntry?.id ?? journal.entries.first?.id {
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
                                                           canSave: pane == .journal && journal.isEditing && journal.hasUnsavedChanges,
                                                           printPost: printPost,
                                                           canPrint: pane == .journal && journal.selectedEntry != nil && !journal.isEditing))
    }

    private var aiMenu: some View {
        let label = remoteAI.enabled ? RemoteAIString.assistance.text(language) : localAI.provider.name
        return Menu {
            Button(LocalAIString.proofread.text(language)) { requestAI(.correction) }
            Button(LocalAIString.reflect.text(language)) { requestAI(.reflection) }
            Button(InterpretationString.generate.text(language)) { requestAI(.interpretation) }
                .disabled(journal.interpretationLoadFailed)
        } label: {
            Label(label, systemImage: "cpu")
        }
        .disabled(!canUseAI)
        .help(label)
    }

    private var canUseAI: Bool { (localAI.enabled && localAI.model != nil) || remoteAI.activeSelection != nil }

    private func requestAI(_ action: DreamAssistanceAction) {
        guard canUseAI, let entry = journal.selectedEntry, !journal.isEditing else { return }
        aiRequest = AIReviewRequest(entry: entry, action: action)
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

    private var panePicker: some View {
        Picker("", selection: $pane) {
            Text(text(.journal)).tag(Pane.journal)
            Text(InterpretationString.archive.text(language)).tag(Pane.interpretations)
        }
        .labelsHidden()
        .pickerStyle(.segmented)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .accessibilityLabel(text(.journal) + " / " + InterpretationString.archive.text(language))
    }

    private var interpretationsSidebar: some View {
        let titles = Dictionary(uniqueKeysWithValues: journal.entries.map { ($0.id, $0.title) })
        let visible = journal.interpretations.filter { item in
            guard interpretationDreamFilter == nil || item.dreamID == interpretationDreamFilter,
                  let title = titles[item.dreamID] else { return false }
            return item.graphNode(title: title).matches(interpretationQuery, locale: locale)
        }
        return VStack(spacing: 0) {
            if interpretationDreamFilter != nil {
                Button(InterpretationString.all.text(language), systemImage: "line.3.horizontal.decrease.circle") {
                    interpretationDreamFilter = nil
                }
                .padding(8)
            }
            List(visible, selection: $interpretationID) { interpretation in
                InterpretationArchiveRow(title: titles[interpretation.dreamID] ?? "", interpretation: interpretation)
                    .tag(interpretation.id)
            }
            .overlay {
                if visible.isEmpty {
                    ContentUnavailableView(
                        journal.interpretationLoadFailed ? InterpretationString.loadFailed.text(language)
                            : journal.interpretations.isEmpty ? InterpretationString.empty.text(language) : text(.noResults),
                        systemImage: journal.interpretationLoadFailed ? "exclamationmark.circle" : "text.bubble"
                    )
                }
            }
        }
        .navigationSplitViewColumnWidth(min: 200, ideal: 256)
    }

    @ViewBuilder private var interpretationDetail: some View {
        if let item = selectedInterpretation, let source = journal.entries.first(where: { $0.id == item.dreamID }) {
            InterpretationReader(title: source.title, interpretation: item, language: language) {
                if journal.selectedEntry?.id == source.id { pane = .journal }
                else { request(.open(source.id)) }
            }
        } else {
            ContentUnavailableView(InterpretationString.choose.text(language), systemImage: "text.bubble")
        }
    }

    private func showInterpretation(_ interpretation: DreamInterpretation, filterToDream: Bool) {
        interpretationID = interpretation.id
        interpretationDreamFilter = filterToDream ? interpretation.dreamID : nil
        interpretationQuery = ""
        pane = .interpretations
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
        guard let id = mapDestination else { return }
        mapDestination = nil
        if pane == .interpretations {
            if let item = journal.interpretations.first(where: { $0.id == id }) {
                showInterpretation(item, filterToDream: false)
            }
        } else if id != journal.selectedEntry?.id {
            request(.open(id))
        }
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
        case .newDream:
            pane = .journal
            journal.newDream()
        case let .open(id):
            pane = .journal
            journal.open(id)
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
