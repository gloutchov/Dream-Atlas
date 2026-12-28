import DreamAtlasAI
import DreamAtlasCore
import DreamAtlasWiki
import SwiftUI

struct JournalAssistantPanel: View {
    private enum Pane: Hashable { case chat, wiki }

    let workspace: JournalAssistantWorkspace
    let scope: ConversationScope
    let language: InterfaceLanguage
    let showSource: (JournalSourceID) -> Void
    let showJournal: () -> Void

    @Environment(LocalAIPreferences.self) private var local
    @Environment(RemoteAIPreferences.self) private var remote
    @State private var pane: Pane = .chat
    @State private var route: AssistantRoute = .local
    @State private var draft = ""
    @State private var includeRemoteWiki = false
    @State private var confirmingClear = false

    private var connection: JournalAssistantConnection? {
        JournalAssistantConnection.selected(route, local: local, remote: remote)
    }

    private var transfer: Binding<JournalAssistantWorkspace.Transfer?> {
        Binding(get: { workspace.pending }, set: { if $0 == nil { workspace.dismissTransfer() } })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker(text(.assistant), selection: $pane) {
                Text(text(.chat)).tag(Pane.chat)
                Text(text(.wiki)).tag(Pane.wiki)
            }
            .labelsHidden()
            .pickerStyle(.segmented)

            Picker(text(.model), selection: $route) {
                ForEach(AssistantRoute.allCases, id: \.self) { value in
                    Text(verbatim: modelLabel(value)).tag(value)
                }
            }

            scopeLabel
            if workspace.journal.isEditing {
                Text(text(.contextOnly)).font(.caption).foregroundStyle(.secondary)
            }
            if connection == nil {
                SettingsLink { Label(text(.configure), systemImage: "gearshape") }
                    .font(.caption)
            }
            if let error = workspace.problem {
                Text(JournalAssistantString.problem(error, language: language))
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("assistant-error")
            }
            if workspace.busy {
                HStack {
                    ProgressView().controlSize(.small).accessibilityLabel(text(.busy))
                    Text(text(.busy)).foregroundStyle(.secondary)
                    Spacer()
                    Button(text(.cancel), action: workspace.cancel)
                }
            }

            Divider()
            switch pane {
            case .chat: chat
            case .wiki:
                JournalWikiPanel(workspace: workspace, scope: scope, language: language, hasConnection: connection != nil,
                                 showSource: showSource) { begin(.wiki($0)) }
            }
        }
        .padding(12)
        .onAppear {
            if connection == nil, JournalAssistantConnection.selected(.remote, local: local, remote: remote) != nil {
                route = .remote
            }
        }
        .onChange(of: scope) { _, _ in
            workspace.cancel()
            draft = ""
            includeRemoteWiki = false
        }
        .onChange(of: connection) { _, _ in
            workspace.cancel()
            includeRemoteWiki = false
        }
        .onChange(of: pane) { _, _ in workspace.cancel() }
        .onChange(of: workspace.latestTurn?.id) { _, _ in
            if workspace.latestTurn?.question == cleanedDraft { draft = "" }
        }
        .onDisappear(perform: workspace.cancel)
        .confirmationDialog(text(.clearChat), isPresented: $confirmingClear, titleVisibility: .visible) {
            Button(text(.newChat), role: .destructive) { workspace.clear(scope); draft = "" }
        }
        .sheet(item: transfer) { transfer in
            JournalTransferReview(transfer: transfer, language: language) { allowWiki in
                workspace.authorize(transfer, allowWiki: allowWiki, language: language, client: makeClient)
            }
        }
    }

    @ViewBuilder private var scopeLabel: some View {
        switch scope {
        case .journal:
            Label(text(.archive), systemImage: "books.vertical")
                .font(.headline)
        case let .dream(id):
            HStack {
                Label(workspace.journal.entries.first { $0.id == id }?.title ?? text(.sourceUnavailable),
                      systemImage: "book.closed")
                    .font(.headline)
                    .lineLimit(2)
                Spacer(minLength: 4)
                Button(action: showJournal) { Image(systemName: "books.vertical") }
                    .help(text(.clearScope))
                    .accessibilityLabel(text(.clearScope))
            }
        }
    }

    private var chat: some View {
        let turns = workspace.turns(in: scope)
        return VStack(alignment: .leading, spacing: 8) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        if turns.isEmpty {
                            Text(text(.emptyChat)).foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        ForEach(turns) { turn in chatTurn(turn).id(turn.id) }
                    }
                    .padding(.vertical, 4)
                }
                .onChange(of: turns.last?.id) { _, id in
                    if let id { proxy.scrollTo(id, anchor: .bottom) }
                }
            }

            if case .journal = scope, route == .remote, !workspace.notes.isEmpty {
                Toggle(text(.includeWiki), isOn: $includeRemoteWiki)
                    .disabled(workspace.busy || workspace.pending != nil)
            }
            TextField(text(.question), text: $draft, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(1...4)
                .accessibilityIdentifier("journal-chat-question")
                .disabled(workspace.busy || workspace.pending != nil)

            HStack {
                Button(text(.newChat)) { confirmingClear = true }
                    .disabled(turns.isEmpty || workspace.busy)
                Spacer()
                Button(text(route == .remote && scope == .journal ? .prepare : .send)) { begin(.chat(cleanedDraft)) }
                    .buttonStyle(.borderedProminent)
                    .disabled(cleanedDraft.isEmpty || connection == nil || workspace.busy || workspace.pending != nil)
                    .accessibilityIdentifier("journal-chat-send")
            }
        }
    }

    private func chatTurn(_ turn: JournalChatTurn) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(verbatim: turn.question).font(.headline).textSelection(.enabled)
            Text(verbatim: turn.answer).textSelection(.enabled)
                .accessibilityIdentifier("journal-chat-answer")
            if !turn.citations.isEmpty {
                DisclosureGroup(text(.sources)) {
                    ForEach(turn.citations) { citation in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(verbatim: "[\(citation.id)]").font(.caption).foregroundStyle(.secondary)
                            AssistantSourceLinks(sources: citation.sources, language: language, showSource: showSource)
                        }
                        .padding(.top, 4)
                    }
                }
                .font(.callout)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 6))
    }

    private var cleanedDraft: String { draft.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func begin(_ operation: JournalAssistantWorkspace.Operation) {
        guard let connection else { return }
        workspace.begin(operation, scope: scope, connection: connection,
                        includeWiki: route == .local || includeRemoteWiki, language: language, client: makeClient)
    }

    private func makeClient(_ connection: JournalAssistantConnection) throws -> any DreamAIClient {
        try connection.client(local: local, remote: remote)
    }

    private func modelLabel(_ route: AssistantRoute) -> String {
        guard let selected = JournalAssistantConnection.selected(route, local: local, remote: remote) else {
            return text(route == .local ? .local : .remote)
        }
        return "\(text(route == .local ? .local : .remote)) · \(selected.provider) · \(selected.model)"
    }

    private func text(_ key: JournalAssistantString) -> String { key.text(language) }
}
