import DreamAtlasCore
import DreamAtlasWiki
import SwiftUI

struct JournalWikiPanel: View {
    let workspace: JournalAssistantWorkspace
    let scope: ConversationScope
    let language: InterfaceLanguage
    let hasConnection: Bool
    let showSource: (JournalSourceID) -> Void
    let analyze: (UUID) -> Void

    @State private var review: WikiNote?
    @State private var notice: String?
    @State private var filter = ""

    private var candidate: UUID? {
        switch scope {
        case let .dream(id): return id
        case .journal:
            let analyzed = Set(workspace.notes.map(\.id))
            return workspace.journal.entries.first { !analyzed.contains($0.id) }?.id
        }
    }

    private var scopedNotes: [WikiNote] {
        switch scope {
        case .journal: return workspace.notes
        case let .dream(id): return workspace.notes.filter { $0.id == id }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if workspace.wikiLoading {
                ProgressView().accessibilityLabel(text(.busy))
                Spacer()
            } else if workspace.wikiUnavailable {
                Text(text(.wikiUnavailable)).foregroundStyle(.red)
            } else {
                Button(text(scope == .journal ? .nextDream : .analyze), systemImage: "sparkles") {
                    if let candidate { analyze(candidate) }
                }
                .disabled(candidate == nil || !hasConnection || workspace.busy || workspace.pending != nil)
                .accessibilityIdentifier("journal-wiki-analyze")

                if workspace.journal.entries.isEmpty { Text(text(.noEntries)).foregroundStyle(.secondary) }
                else if candidate == nil { Text(text(.wikiComplete)).foregroundStyle(.secondary) }
                if let notice { Text(notice).font(.caption) }

                if scopedNotes.isEmpty {
                    Text(text(.wikiEmpty)).foregroundStyle(.secondary)
                    Spacer()
                } else {
                    if scope == .journal {
                        TextField(text(.searchWiki), text: $filter)
                            .textFieldStyle(.roundedBorder)
                    }
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            let matches = scopedNotes.filter(matches)
                            if matches.isEmpty { Text(text(.noWikiResults)).foregroundStyle(.secondary) }
                            ForEach(matches) { note in
                                DisclosureGroup(note.title) { details(note) }
                                    .padding(.vertical, 4)
                            }
                        }
                    }
                }
            }
        }
        .onChange(of: scope) { _, _ in filter = ""; notice = nil; review = nil }
        .sheet(item: $review) { note in
            WikiTagReview(note: note, current: tags(for: note), language: language) { selection in
                try workspace.apply(selection, from: note)
                notice = text(.tagsApplied)
            }
        }
    }

    private func matches(_ note: WikiNote) -> Bool {
        let query = filter.trimmingCharacters(in: .whitespacesAndNewlines)
        return query.isEmpty || note.title.localizedCaseInsensitiveContains(query)
            || note.indexText.localizedCaseInsensitiveContains(query)
    }

    private func tags(for note: WikiNote) -> Set<String> {
        workspace.journal.entries.first { $0.id == note.id }?.tags ?? []
    }

    private func details(_ note: WikiNote) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(note.topics.enumerated()), id: \.offset) { _, topic in
                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: topic.name).font(.headline)
                    Text(verbatim: topic.summary).textSelection(.enabled)
                }
            }
            if !note.tags.isEmpty {
                Text(text(.suggestedTags)).font(.headline)
                Text(verbatim: note.tags.map { "#" + $0 }.joined(separator: " · ")).textSelection(.enabled)
                Button(text(.reviewed)) { review = note }
                    .disabled(workspace.journal.isEditing)
            }
            if !note.aliases.isEmpty {
                Text(text(.aliases)).font(.headline)
                ForEach(Array(note.aliases.enumerated()), id: \.offset) { _, alias in
                    Text(verbatim: "#\(alias.tag) ↔ #\(alias.synonym)")
                }
            }
            if !note.links.isEmpty {
                Text(text(.relations)).font(.headline)
                ForEach(Array(note.links.enumerated()), id: \.offset) { _, link in
                    Text(verbatim: link.reason)
                    AssistantSourceLinks(sources: note.sources.filter { $0.id == link.from || $0.id == link.to },
                                         language: language, showSource: showSource)
                }
            }
            Text(text(.sources)).font(.headline)
            AssistantSourceLinks(sources: note.sources, language: language, showSource: showSource)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 6)
    }

    private func text(_ key: JournalAssistantString) -> String { key.text(language) }
}

struct AssistantSourceLinks: View {
    let sources: [WikiReference]
    let language: InterfaceLanguage
    let showSource: (JournalSourceID) -> Void

    var body: some View {
        ForEach(sources, id: \.id) { source in
            Button {
                showSource(source.id)
            } label: {
                Label {
                    Text(verbatim: source.id.kind == .dream ? source.title
                         : InterpretationString.archive.text(language) + " · " + source.title)
                } icon: {
                    Image(systemName: source.id.kind == .dream ? "book.closed" : "text.bubble")
                }
            }
            .buttonStyle(.link)
            .font(.callout)
        }
    }
}

private struct WikiTagReview: View {
    let note: WikiNote
    let current: Set<String>
    let language: InterfaceLanguage
    let save: (Set<String>) throws -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var selection: Set<String> = []
    @State private var issue: String?

    private var available: [String] { note.tags.filter { !current.contains($0) } }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(text(.applyTitle)).font(.headline)
            Text(verbatim: note.title)
            Text(text(available.isEmpty ? .noTags : .applyMessage))
            ForEach(available, id: \.self) { tag in
                Toggle("#" + tag, isOn: Binding(get: { selection.contains(tag) }, set: {
                    if $0 { selection.insert(tag) } else { selection.remove(tag) }
                }))
            }
            if let issue { Text(issue).foregroundStyle(.red) }
            HStack {
                Spacer()
                Button(text(.cancel)) { dismiss() }.keyboardShortcut(.cancelAction)
                Button(text(.apply)) {
                    do { try save(selection); dismiss() }
                    catch { issue = JournalAssistantString.problem(error, language: language) }
                }
                .buttonStyle(.borderedProminent)
                .disabled(selection.isEmpty)
            }
        }
        .padding(16)
        .frame(width: 380)
    }

    private func text(_ key: JournalAssistantString) -> String { key.text(language) }
}
