import DreamAtlasAI
import DreamAtlasCore
import SwiftUI

struct OllamaReviewRequest: Identifiable {
    let id = UUID()
    let entry: DreamEntry
    let action: DreamAssistanceAction
}

struct OllamaReviewSheet: View {
    let request: OllamaReviewRequest
    let language: InterfaceLanguage
    let apply: (StoryDocument, DreamEntry) throws -> Void
    @Environment(OllamaPreferences.self) private var preferences
    @Environment(\.dismiss) private var dismiss
    @State private var runID: UUID?
    @State private var result: DreamAssistanceResult?
    @State private var issue: OllamaError?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(text(request.action == .correction ? .proofread : .reflect))
                .font(.title2.bold())
            if let result {
                review(result)
            } else if runID != nil {
                ProgressView(text(.running))
            } else {
                Text(text(.localConsent))
                if let model = preferences.model {
                    Label { Text(verbatim: model) } icon: { Image(systemName: "cpu") }
                        .foregroundStyle(.secondary)
                }
            }
            if let issue {
                Label(text(.issue(issue)), systemImage: "exclamationmark.circle").foregroundStyle(.red)
            }
            HStack {
                Spacer()
                Button(text(.close)) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                if runID != nil {
                    Button(text(.cancel)) { runID = nil }
                } else if case let .correction(story) = result, story != request.entry.dream.story {
                    Button(text(.edit)) { openEditor(with: story) }.buttonStyle(.borderedProminent)
                } else if result == nil {
                    Button(text(.run)) {
                        issue = nil
                        runID = UUID()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!preferences.enabled || preferences.model == nil)
                }
            }
        }
        .padding(20)
        .frame(width: 720)
        .task(id: runID) {
            guard runID != nil, preferences.enabled, let model = preferences.model else { return }
            await run(model: model)
        }
        .onChange(of: preferences.enabled) { _, _ in dismiss() }
        .onChange(of: preferences.port) { _, _ in dismiss() }
        .onChange(of: preferences.model) { _, _ in dismiss() }
    }

    @ViewBuilder private func review(_ result: DreamAssistanceResult) -> some View {
        switch result {
        case let .correction(story) where story == request.entry.dream.story:
            Label(text(.unchanged), systemImage: "checkmark.circle")
        case let .correction(story):
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(text(.original)).font(.headline)
                    storyText(request.entry.dream.story.plainText)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text(text(.proposed)).font(.headline)
                    storyText(story.plainText)
                }
            }
        case let .reflection(content):
            storyText(content)
        }
    }

    private func storyText(_ content: String) -> some View {
        ScrollView {
            Text(verbatim: content)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
        }
        .frame(height: 240)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 8))
    }

    private func run(model: String) async {
        defer { if !Task.isCancelled { runID = nil } }
        do {
            let client = OllamaClient(port: preferences.port, limits: preferences.limits)
            let generated = try await DreamAssistance(client: client)
                .run(request.action, story: request.entry.dream.story, model: model, language: language)
            try Task.checkCancellation()
            result = generated
        } catch {
            guard !Task.isCancelled else { return }
            issue = (error as? OllamaError) ?? .invalidResponse
        }
    }

    private func openEditor(with story: StoryDocument) {
        do {
            try apply(story, request.entry)
            dismiss()
        } catch JournalError.entryChanged {
            issue = .storyChanged
        } catch {
            issue = .invalidResponse
        }
    }

    private func text(_ key: OllamaString) -> String { key.text(language) }
}
