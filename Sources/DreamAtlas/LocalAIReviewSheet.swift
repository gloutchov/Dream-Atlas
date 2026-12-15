import DreamAtlasAI
import DreamAtlasCore
import SwiftUI

struct LocalAIReviewRequest: Identifiable {
    let id = UUID()
    let entry: DreamEntry
    let action: DreamAssistanceAction
}

struct LocalAIReviewSheet: View {
    enum Scope { case savedStory, selection }

    let original: StoryDocument
    let action: DreamAssistanceAction
    let scope: Scope
    let language: InterfaceLanguage
    var saveInterpretation: ((InterpretationContent) throws -> Void)? = nil
    let apply: (StoryDocument) throws -> Void
    @Environment(LocalAIPreferences.self) private var preferences
    @Environment(\.dismiss) private var dismiss
    @State private var runID: UUID?
    @State private var result: DreamAssistanceResult?
    @State private var issue: LocalAIError?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(heading)
                .font(.title2.bold())
            if let result {
                review(result)
            } else if runID != nil {
                ProgressView(text(.running))
            } else {
                Text(text(scope == .selection ? .selectionConsent : .localConsent))
                if let model = preferences.model {
                    Label { Text(verbatim: "\(preferences.provider.name) · \(model)") } icon: { Image(systemName: "cpu") }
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
                } else if case let .correction(story) = result, story != original {
                    Button(text(scope == .selection ? .applySelection : .edit)) { accept { try apply(story) } }.buttonStyle(.borderedProminent)
                } else if case let .interpretation(content) = result, let saveInterpretation {
                    Button(InterpretationString.save.text(language)) { accept { try saveInterpretation(content) } }
                        .buttonStyle(.borderedProminent)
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
        .onChange(of: preferences.provider) { _, _ in dismiss() }
        .onChange(of: preferences.enabled) { _, _ in dismiss() }
        .onChange(of: preferences.port) { _, _ in dismiss() }
        .onChange(of: preferences.model) { _, _ in dismiss() }
    }

    @ViewBuilder private func review(_ result: DreamAssistanceResult) -> some View {
        switch result {
        case let .correction(story) where story == original:
            Label(text(.unchanged), systemImage: "checkmark.circle")
        case let .correction(story):
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(text(.original)).font(.headline)
                    storyText(original.plainText)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text(text(.proposed)).font(.headline)
                    storyText(story.plainText)
                }
            }
        case let .reflection(content):
            storyText(content)
        case let .interpretation(content):
            storyText(content.text)
            Text(verbatim: content.tags.map { "#" + $0 }.joined(separator: " · "))
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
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
            let client = try preferences.client(port: preferences.port)
            let generated = try await DreamAssistance(client: client)
                .run(action, story: original, model: model, language: language)
            try Task.checkCancellation()
            result = generated
        } catch {
            guard !Task.isCancelled else { return }
            issue = (error as? LocalAIError) ?? .invalidResponse
        }
    }

    private func accept(_ operation: () throws -> Void) {
        do {
            try operation()
            dismiss()
        } catch JournalError.entryChanged {
            issue = .storyChanged
        } catch JournalError.bodyTooLong {
            issue = .storyTooLong
        } catch {
            issue = action == .interpretation ? .interpretationSaveFailed : .invalidResponse
        }
    }

    private var heading: String {
        if scope == .selection { return text(.proofreadSelection) }
        switch action {
        case .correction: return text(.proofread)
        case .reflection: return text(.reflect)
        case .interpretation: return InterpretationString.generate.text(language)
        }
    }

    private func text(_ key: LocalAIString) -> String { key.text(language) }
}
