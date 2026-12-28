import DreamAtlasCore
import SwiftUI

enum AutomaticTagString {
    case section, enabled, model, startup(Int), authorize, later, working, finished(Int, Int), stop, dismiss

    func text(_ language: InterfaceLanguage) -> String {
        switch (self, language) {
        case (.section, .italian): "Tag automatici"
        case (.section, .english): "Automatic Tags"
        case (.enabled, .italian): "Aggiungi tag ai racconti senza tag"
        case (.enabled, .english): "Add tags to untagged stories"
        case (.model, .italian): "AI per i tag"
        case (.model, .english): "AI for tags"
        case let (.startup(count), .italian):
            count == 1 ? "Vuoi aggiungere tag a 1 racconto?" : "Vuoi aggiungere tag a \(count) racconti?"
        case let (.startup(count), .english):
            count == 1 ? "Add tags to 1 story?" : "Add tags to \(count) stories?"
        case (.authorize, .italian): "Aggiungi tag"
        case (.authorize, .english): "Add Tags"
        case (.later, .italian): "Più tardi"
        case (.later, .english): "Later"
        case (.working, .italian): "Elaborazione dei tag…"
        case (.working, .english): "Generating tags…"
        case let (.finished(updated, failed), .italian):
            "Racconti aggiornati: \(updated)" + (failed > 0 ? " · Errori: \(failed)" : "")
        case let (.finished(updated, failed), .english):
            "Stories updated: \(updated)" + (failed > 0 ? " · Errors: \(failed)" : "")
        case (.stop, .italian): "Interrompi"
        case (.stop, .english): "Stop"
        case (.dismiss, .italian): "Chiudi"
        case (.dismiss, .english): "Close"
        }
    }
}

struct AutomaticTaggingControls: ViewModifier {
    let tagger: AutomaticDreamTags
    let language: InterfaceLanguage
    @State private var checkedAtStartup = false
    @State private var showingPrompt = false
    @State private var candidates: [UUID] = []
    @State private var proposedConnection: JournalAssistantConnection?

    func body(content: Content) -> some View {
        content
            .task {
                guard !checkedAtStartup else { return }
                checkedAtStartup = true
                candidates = tagger.startupCandidates
                proposedConnection = tagger.connection
                showingPrompt = !candidates.isEmpty
            }
            .onChange(of: tagger.connection) { _, _ in
                showingPrompt = false
                tagger.cancel()
            }
            .alert(text(.startup(candidates.count)), isPresented: $showingPrompt) {
                Button(text(.authorize)) {
                    guard tagger.connection == proposedConnection else { return }
                    tagger.enqueue(candidates, language: language)
                }
                Button(text(.later), role: .cancel) {}
            } message: {
                if let connection = proposedConnection {
                    Text(verbatim: "\(connection.provider) · \(connection.model) · \(connection.host)")
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if let status = tagger.status {
                    HStack {
                        switch status {
                        case .working:
                            ProgressView(text(.working)).controlSize(.small)
                            Spacer()
                            Button(text(.stop), action: tagger.cancel)
                        case let .finished(updated, failed):
                            Text(text(.finished(updated, failed)))
                            Spacer()
                            Button(text(.dismiss), action: tagger.cancel)
                        }
                    }
                    .padding(8)
                    .background(.bar)
                }
            }
    }

    private func text(_ key: AutomaticTagString) -> String { key.text(language) }
}
