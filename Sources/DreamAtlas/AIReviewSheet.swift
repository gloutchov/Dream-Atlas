import DreamAtlasAI
import DreamAtlasCore
import SwiftUI

struct AIReviewRequest: Identifiable {
    let id = UUID()
    let entry: DreamEntry
    let action: DreamAssistanceAction
}

struct AIReviewSheet: View {
    enum Scope { case savedStory, selection }
    private enum Route: Hashable { case local, remote }

    private struct Run {
        let id = UUID()
        let client: any DreamAIClient
        let request: DreamAssistance.Request
        let model: String
        var remoteSelection: RemoteAIPreferences.Selection? = nil
    }

    let original: StoryDocument
    let action: DreamAssistanceAction
    let scope: Scope
    let language: InterfaceLanguage
    var saveInterpretation: ((InterpretationContent) throws -> Void)? = nil
    let apply: (StoryDocument) throws -> Void
    @Environment(LocalAIPreferences.self) private var preferences
    @Environment(RemoteAIPreferences.self) private var remote
    @Environment(\.dismiss) private var dismiss
    @State private var routeChoice: Route?
    @State private var execution: Run?
    @State private var result: DreamAssistanceResult?
    @State private var issue: LocalAIError?

    @State private var remoteIssue: RemoteAIError?

    private var route: Route {
        routeChoice ?? (preferences.enabled && (preferences.model != nil || !remote.enabled) ? .local : .remote)
    }

    var body: some View {
        let limits = route == .remote ? remote.limits : preferences.limits
        let prepared = Result { try DreamAssistance.prepare(action, story: original, limits: limits, language: language) }
        VStack(alignment: .leading, spacing: 16) {
            Text(heading)
                .font(.title2.bold())
            if let result {
                review(result)
            } else if execution != nil {
                ProgressView(route == .remote ? remoteText(.running) : text(.running))
                if route == .remote { Text(remoteText(.interruption)).foregroundStyle(.secondary) }
            } else {
                consent(prepared)
            }
            if let issue {
                Label(text(.issue(issue)), systemImage: "exclamationmark.circle").foregroundStyle(.red)
            }
            if let remoteIssue {
                Label(remoteText(.issue(remoteIssue)), systemImage: "exclamationmark.circle").foregroundStyle(.red)
            }
            HStack {
                Spacer()
                Button(text(.close)) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                if execution != nil {
                    Button(text(.cancel)) { execution = nil }
                } else if case let .correction(story) = result, story != original {
                    Button(text(scope == .selection ? .applySelection : .edit)) { accept { try apply(story) } }.buttonStyle(.borderedProminent)
                } else if case let .interpretation(content) = result, let saveInterpretation {
                    Button(InterpretationString.save.text(language)) { accept { try saveInterpretation(content) } }
                        .buttonStyle(.borderedProminent)
                } else if result == nil {
                    let selection = remote.activeSelection
                    Button(route == .remote ? remoteText(.send) : text(.run)) {
                        if let request = try? prepared.get() { start(request, remoteSelection: selection) }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled((try? prepared.get()) == nil || (route == .remote ? selection == nil : preferences.model == nil))
                }
            }
        }
        .padding(20)
        .frame(width: 720)
        .task(id: execution?.id) {
            if let execution { await generate(execution) }
        }
        .onChange(of: preferences.provider) { _, _ in dismiss() }
        .onChange(of: preferences.enabled) { _, _ in dismiss() }
        .onChange(of: preferences.port) { _, _ in dismiss() }
        .onChange(of: preferences.model) { _, _ in dismiss() }
        .onChange(of: remote.activeSelection) { _, _ in dismiss() }
        .onChange(of: remote.enabled) { _, _ in dismiss() }
        .onDisappear { execution = nil }
    }

    @ViewBuilder private func consent(_ prepared: Result<DreamAssistance.Request, any Error>) -> some View {
        if preferences.enabled && remote.enabled {
            Picker(remoteText(.processing), selection: Binding(get: { route }, set: { choice in
                routeChoice = choice
                issue = nil
                remoteIssue = nil
            })) {
                Text(text(.settings)).tag(Route.local)
                Text(remoteText(.settings)).tag(Route.remote)
            }
            .pickerStyle(.segmented)
        }
        if route == .remote {
            if let selected = remote.activeSelection {
                Label { Text(verbatim: "\(selected.provider.name) · \(selected.model)") } icon: { Image(systemName: "cloud") }
                Text(verbatim: selected.provider.host).foregroundStyle(.secondary)
                Text(remoteText(.consent))
                if let request = try? prepared.get() {
                    Text(remoteText(.preview)).font(.headline)
                    storyText(request.previewText)
                }
            } else {
                Text(remoteText(remote.cloudConsent.allowed ? .chooseModelInSettings : .cloudPermissionRequired))
            }
        } else {
            Text(text(scope == .selection ? .selectionConsent : .localConsent))
            if let model = preferences.model {
                Label { Text(verbatim: "\(preferences.provider.name) · \(model)") } icon: { Image(systemName: "cpu") }
                    .foregroundStyle(.secondary)
            }
        }
        if case let .failure(error) = prepared {
            if case let .inputTooLong(bytes, limit) = error as? LocalAIError {
                Label(AISettingsString.overLimit(bytes, limit, remote: route == .remote).text(language),
                      systemImage: "exclamationmark.circle")
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Label(text(.issue((error as? LocalAIError) ?? .invalidResponse)), systemImage: "exclamationmark.circle")
                    .foregroundStyle(.red)
            }
        }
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

    private func start(_ request: DreamAssistance.Request, remoteSelection: RemoteAIPreferences.Selection?) {
        issue = nil
        remoteIssue = nil
        do {
            switch route {
            case .local:
                guard preferences.enabled, let model = preferences.model else { return }
                execution = Run(client: try preferences.client(port: preferences.port), request: request, model: model)
            case .remote:
                guard let remoteSelection else { return }
                let client = try remote.client(for: remoteSelection)
                execution = Run(client: client, request: request, model: remoteSelection.model, remoteSelection: remoteSelection)
            }
        } catch let error as RemoteAIError { remoteIssue = error }
        catch { issue = (error as? LocalAIError) ?? .invalidResponse }
    }

    private func generate(_ run: Run) async {
        defer { if execution?.id == run.id { execution = nil } }
        if let selection = run.remoteSelection, remote.activeSelection != selection { return }
        do {
            let generated = try await DreamAssistance(client: run.client).run(run.request, model: run.model)
            try Task.checkCancellation()
            guard execution?.id == run.id else { return }
            result = generated
        } catch {
            guard !Task.isCancelled, execution?.id == run.id else { return }
            if let error = error as? RemoteAIError { remoteIssue = error }
            else { issue = (error as? LocalAIError) ?? .invalidResponse }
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
    private func remoteText(_ key: RemoteAIString) -> String { key.text(language) }
}
