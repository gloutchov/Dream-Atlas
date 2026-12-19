import DreamAtlasAI
import DreamAtlasCore
import SwiftUI

struct RemoteAISettingsView: View {
    private struct Probe: Equatable {
        let id = UUID()
        let selection: RemoteAIPreferences.Selection
    }

    let language: InterfaceLanguage
    @Environment(RemoteAIPreferences.self) private var preferences
    @State private var keyInput = ""
    @State private var keySaved = false
    @State private var modelInput = ""
    @State private var workspaceInput = ""
    @State private var confirmingRemoval = false
    @State private var feedback: RemoteAIString?
    @State private var probe: Probe?

    var body: some View {
        @Bindable var preferences = preferences
        Form {
            Toggle(text(.enabled), isOn: $preferences.enabled)
            Picker(local(.provider), selection: $preferences.provider) {
                ForEach(RemoteAIProvider.allCases, id: \.self) { Text(verbatim: $0.name).tag($0) }
            }
            Text(verbatim: preferences.provider.host).foregroundStyle(.secondary)
            Section {
                HStack {
                    SecureField(text(.key), text: $keyInput, prompt: Text(local(.keyPrompt)))
                    Button(local(.saveKey)) { updateKey(removing: false) }
                        .disabled(keyInput.isEmpty)
                    Button(local(.removeKey), role: .destructive) { confirmingRemoval = true }
                        .disabled(!keySaved)
                }
                Text(text(keySaved ? .keySaved : .keyMissing)).foregroundStyle(.secondary)
            }
            .disabled(probe != nil)
            Section {
                TextField(text(.model), text: $modelInput)
                    .help(text(.modelHint))
                if preferences.provider == .claude { TextField(text(.workspace), text: $workspaceInput) }
                HStack {
                    Button(text(.saveConfiguration), action: saveConfiguration)
                    Button(text(.verify), action: check)
                        .disabled(!keySaved || preferences.configuredSelection == nil || configurationEdited)
                        .help(text(.verifyHelp))
                }
            }
            .disabled(probe != nil)
            if probe != nil { ProgressView(text(.verifying)) }
            if let feedback { Text(text(feedback)).fixedSize(horizontal: false, vertical: true) }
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
            Button(local(.removeKey), role: .destructive) { updateKey(removing: true) }
        }
        .task(id: probe) {
            if let probe { await verify(probe) }
        }
    }

    private var configurationEdited: Bool {
        modelInput != (preferences.model ?? "")
            || (preferences.provider == .claude && workspaceInput != (preferences.workspace ?? ""))
    }

    private func reset() {
        probe = nil
        feedback = nil
        keyInput = ""
        modelInput = preferences.model ?? ""
        workspaceInput = preferences.workspace ?? ""
        updateKeyStatus()
    }

    private func updateKeyStatus() {
        do { keySaved = try preferences.hasKey() }
        catch { keySaved = false; feedback = .issue(.keychain) }
    }

    private func updateKey(removing: Bool) {
        do {
            if removing { try preferences.removeKey() }
            else { try preferences.saveKey(keyInput.trimmingCharacters(in: .whitespacesAndNewlines)) }
            keyInput = ""
            feedback = nil
            updateKeyStatus()
        } catch LocalAIError.credential { feedback = .issue(.credential) }
        catch { feedback = .issue(.keychain) }
    }

    private func saveConfiguration() {
        do {
            try preferences.saveConfiguration(model: modelInput.trimmingCharacters(in: .whitespacesAndNewlines),
                                              workspace: workspaceInput.trimmingCharacters(in: .whitespacesAndNewlines))
            modelInput = preferences.model ?? ""
            workspaceInput = preferences.workspace ?? ""
            feedback = .savedConfiguration
        } catch { feedback = .issue((error as? RemoteAIError) ?? .model) }
    }

    private func check() {
        guard let selection = preferences.configuredSelection else { return }
        feedback = nil
        probe = Probe(selection: selection)
    }

    private func verify(_ requested: Probe) async {
        defer { if probe == requested { probe = nil } }
        do {
            let client = try preferences.client(for: requested.selection, requiresOptIn: false)
            try await client.verify(model: requested.selection.model)
            guard !Task.isCancelled, probe == requested else { return }
            feedback = .verified
        } catch {
            guard !Task.isCancelled, probe == requested else { return }
            feedback = .issue((error as? RemoteAIError) ?? .unavailable)
        }
    }

    private func text(_ key: RemoteAIString) -> String { key.text(language) }
    private func local(_ key: LocalAIString) -> String { key.text(language) }
}
