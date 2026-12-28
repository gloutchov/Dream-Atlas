import DreamAtlasAI
import DreamAtlasCore
import SwiftUI

struct RemoteAISettingsView: View {
    private struct Probe: Equatable {
        let id = UUID()
        let connection: RemoteAIPreferences.Connection
    }

    let language: InterfaceLanguage
    @Environment(RemoteAIPreferences.self) private var preferences
    @State private var keyInput = ""
    @State private var keySaved = false
    @State private var workspaceInput = ""
    @State private var confirmingRemoval = false
    @State private var feedback: RemoteAIString?
    @State private var probe: Probe?

    var body: some View {
        @Bindable var preferences = preferences
        @Bindable var cloudConsent = preferences.cloudConsent
        Form {
            Toggle(text(.enabled), isOn: $preferences.enabled)
            Picker(local(.provider), selection: $preferences.provider) {
                ForEach(RemoteAIProvider.allCases, id: \.self) { Text(verbatim: $0.name).tag($0) }
            }
            Text(verbatim: preferences.provider.host).foregroundStyle(.secondary)
            Section {
                Toggle(text(.cloudPermission), isOn: $cloudConsent.allowed)
                Text(text(.cloudPermissionDetail)).font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section {
                HStack {
                    SecureField(text(.key), text: $keyInput, prompt: Text(local(.keyPrompt)))
                    Button(local(.saveKey)) { saveKey() }
                        .disabled(enteredKey.isEmpty)
                    Button(local(.removeKey), role: .destructive) { confirmingRemoval = true }
                        .disabled(!keySaved)
                }
                Text(text(keySaved ? .keySaved : .keyMissing)).foregroundStyle(.secondary)
            }
            .disabled(probe != nil)
            Section {
                if preferences.provider == .claude { TextField(text(.workspace), text: $workspaceInput) }
                Button(text(enteredKey.isEmpty ? .verify : .saveAndVerify), action: check)
                    .disabled(!keySaved && enteredKey.isEmpty)
                    .help(text(.verifyHelp))
                Picker(text(.model), selection: $preferences.model) {
                    Text(text(.chooseModel)).tag(nil as String?)
                    ForEach(preferences.availableModels, id: \.self) { model in
                        Text(verbatim: model).tag(Optional(model))
                    }
                }
                .disabled(preferences.availableModels.isEmpty)
            }
            .disabled(probe != nil)
            if probe != nil { ProgressView(text(.verifying)) }
            if let feedback { Text(text(feedback)).fixedSize(horizontal: false, vertical: true) }
            AIStoryLimitSettings(language: language, preference: preferences.storyLimit)
            if preferences.provider == .openAI {
                OpenAIImageSettingsView(preferences: preferences.images, keySaved: keySaved, language: language)
            }
        }
        .formStyle(.grouped)
        .onAppear(perform: reset)
        .onChange(of: preferences.provider) { _, _ in reset() }
        .onDisappear {
            keyInput = ""
            if probe != nil { feedback = nil }
            probe = nil
        }
        .confirmationDialog(text(.removeConfirmation), isPresented: $confirmingRemoval, titleVisibility: .visible) {
            Button(local(.removeKey), role: .destructive, action: removeKey)
        }
        .task(id: probe) {
            if let probe { await loadModels(probe) }
        }
    }

    private var enteredKey: String { keyInput.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func reset() {
        probe = nil
        feedback = nil
        confirmingRemoval = false
        keyInput = ""
        workspaceInput = preferences.workspace ?? ""
        updateKeyStatus()
    }

    private func updateKeyStatus() {
        do { keySaved = try preferences.hasKey() }
        catch { keySaved = false; feedback = .issue(.keychain) }
    }

    private func saveKey() {
        do {
            try persistKey()
            feedback = nil
        } catch { feedback = .issue(keyIssue(error)) }
    }

    private func persistKey() throws {
        try preferences.saveKey(enteredKey)
        keyInput = ""
        keySaved = true
    }

    private func removeKey() {
        do {
            try preferences.removeKey()
            keyInput = ""
            keySaved = false
            feedback = nil
        } catch { feedback = .issue(keyIssue(error)) }
    }

    private func check() {
        do {
            try preferences.saveWorkspace(workspaceInput.trimmingCharacters(in: .whitespacesAndNewlines))
            if !enteredKey.isEmpty { try persistKey() }
            feedback = nil
            probe = Probe(connection: preferences.connection)
        } catch { feedback = .issue((error as? RemoteAIError) ?? keyIssue(error)) }
    }

    private func loadModels(_ requested: Probe) async {
        defer { if probe == requested { probe = nil } }
        do {
            let models = try await preferences.refreshCatalog(for: requested.connection)
            guard !Task.isCancelled, probe == requested else { return }
            feedback = models.isEmpty ? .noModels : .verified
        } catch {
            guard !Task.isCancelled, probe == requested else { return }
            feedback = .issue((error as? RemoteAIError) ?? .unavailable)
        }
    }

    private func keyIssue(_ error: any Error) -> RemoteAIError {
        (error as? LocalAIError) == .credential ? .credential : .keychain
    }

    private func text(_ key: RemoteAIString) -> String { key.text(language) }
    private func local(_ key: LocalAIString) -> String { key.text(language) }
}
