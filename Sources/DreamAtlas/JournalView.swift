import DreamAtlasCore
import SwiftUI

struct JournalView: View {
    private enum Action: Equatable {
        case newDream, open(UUID), delete
    }

    let journal: JournalSession
    let language: InterfaceLanguage
    @Environment(\.locale) private var locale
    @State private var query = ""
    @State private var pendingAction: Action?
    @State private var showingMap = false
    @State private var mapDestination: UUID?

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            if let draft = journal.draft {
                let editorID = journal.editorID
                DreamEditor(draft: Binding(get: { journal.editorID == editorID ? journal.draft ?? draft : draft }, set: {
                    if journal.editorID == editorID { journal.update($0) }
                }), language: language, limits: journal.limits, hasChanges: journal.hasUnsavedChanges, issue: journal.issue)
                .id(editorID)
            } else if let issue = journal.issue {
                ContentUnavailableView(text(InterfaceString(error: issue)), systemImage: "exclamationmark.circle")
            } else {
                ContentUnavailableView(text(.chooseDream), systemImage: "book.closed")
            }
        }
        .searchable(text: $query, placement: .sidebar, prompt: Text(text(.search)))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(text(.newDream), systemImage: "square.and.pencil") { request(.newDream) }
                    .help(text(.newDream))
            }
            ToolbarItem(placement: .automatic) {
                Button(text(.map), systemImage: "point.3.connected.trianglepath.dotted") { showingMap = true }
                    .keyboardShortcut("m", modifiers: [.command, .shift])
                    .disabled(journal.selectedEntry == nil)
                    .help(text(.map))
            }
            if journal.draft != nil {
                ToolbarItemGroup(placement: .automatic) {
                    if journal.selectedEntry != nil {
                        Button(text(.delete), systemImage: "trash") { request(.delete) }
                            .help(text(.delete))
                    }
                    Button(text(.save), action: journal.save)
                        .disabled(!journal.hasUnsavedChanges)
                }
            }
        }
        .confirmationDialog(text(pendingAction == .delete ? .deleteTitle : .discardTitle),
                            isPresented: confirmationPresented, titleVisibility: .visible) {
            if let action = pendingAction {
                Button(text(action == .delete ? .delete : .discard), role: .destructive) { perform(action) }
            }
            Button(text(.cancel), role: .cancel) { pendingAction = nil }
        } message: {
            if pendingAction == .delete { Text(text(.deleteMessage)) }
        }
        .sheet(isPresented: $showingMap, onDismiss: openMapDestination) {
            if let origin = journal.selectedEntry?.id {
                CorrelationMapView(graph: CorrelationGraph(entries: journal.entries), origin: origin, language: language) { id in
                    mapDestination = id
                    showingMap = false
                }
            }
        }
        .focusedSceneValue(\.journalActions, JournalActions(newDream: { request(.newDream) }, save: journal.save,
                                                           canSave: journal.hasUnsavedChanges))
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
        .navigationTitle(text(.journal))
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

    private func perform(_ action: Action) {
        pendingAction = nil
        switch action {
        case .newDream: journal.newDream()
        case let .open(id): journal.open(id)
        case .delete: journal.deleteSelected()
        }
    }

    private func text(_ string: InterfaceString) -> String { string.text(in: language) }
}
