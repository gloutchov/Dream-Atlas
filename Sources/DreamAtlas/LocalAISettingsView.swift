import DreamAtlasAI
import DreamAtlasCore
import SwiftUI

struct LocalAISettingsView: View {
    private struct Probe: Equatable {
        let id = UUID()
        let provider: LocalAIProvider
        let port: Int
    }

    let language: InterfaceLanguage
    @Environment(LocalAIPreferences.self) private var preferences
    @State private var portText = ""
    @State private var models = [String]()
    @State private var probe: Probe?
    @State private var feedback: LocalAIString?
    @State private var keyInput = ""
    @State private var keySaved = false

    var body: some View {
        @Bindable var preferences = preferences
        Form {
            Toggle(text(.enabled), isOn: $preferences.enabled)
            Picker(text(.provider), selection: $preferences.provider) {
                ForEach(LocalAIProvider.allCases, id: \.self) { provider in
                    Text(verbatim: provider.name).tag(provider)
                }
            }
            Text(text(serverHint))
                .foregroundStyle(.secondary)
            TextField(text(.port), text: $portText)
                .monospacedDigit()
                .disabled(probe != nil)
            if preferences.provider.supportsCredentials { keyControls }
            Button(text(.check), action: check)
                .disabled(probe != nil)
            Picker(text(.model), selection: $preferences.model) {
                Text(text(.chooseModel)).tag(nil as String?)
                ForEach(models, id: \.self) { model in Text(verbatim: model).tag(Optional(model)) }
            }
            .disabled(models.isEmpty || probe != nil)
            if let feedback { Text(text(feedback)).fixedSize(horizontal: false, vertical: true) }
            AIStoryLimitSettings(language: language, preference: preferences.storyLimit)
            LocalAIAdvancedSettings(language: language, preferences: preferences)
        }
        .formStyle(.grouped)
        .onAppear(perform: reset)
        .onChange(of: preferences.provider) { _, _ in reset() }
        .onChange(of: portText) { _, _ in
            refreshKeyStatus()
            if enteredPort != preferences.port { models = [] }
            else if models.isEmpty { models = preferences.model.map { [$0] } ?? [] }
        }
        .task(id: probe) {
            guard let probe else { return }
            await loadModels(probe)
        }
        .onDisappear {
            keyInput = ""
            if probe != nil { feedback = nil }
            probe = nil
        }
    }

    private var serverHint: LocalAIString {
        switch preferences.provider {
        case .ollama: .cloudRequired
        case .strata: .strataServerRequired
        default: .serverRequired
        }
    }

    private var keyControls: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                SecureField(text(.key), text: $keyInput, prompt: Text(text(.keyPrompt)))
                    .textFieldStyle(.roundedBorder)
                Button(text(.saveKey)) { updateKey(removing: false) }
                    .disabled(keyInput.isEmpty || enteredPort == nil)
                Button(text(.removeKey)) { updateKey(removing: true) }
                    .disabled(!keySaved || enteredPort == nil)
            }
            Text(text(keySaved ? .keySaved : preferences.provider == .unsloth ? .inferenceKey : .optionalKey))
                .foregroundStyle(.secondary)
        }
        .disabled(probe != nil)
    }

    private var enteredPort: Int? {
        guard let port = Int(portText.trimmingCharacters(in: .whitespacesAndNewlines)),
              LocalAILimits.validPort(port) else { return nil }
        return port
    }

    private var currentCredentials: AICredentials? {
        guard preferences.provider.supportsCredentials, let enteredPort else { return nil }
        return AICredentials(slot: .local(preferences.provider, port: enteredPort))
    }

    private func reset() {
        probe = nil
        feedback = nil
        keyInput = ""
        portText = String(preferences.port)
        models = preferences.model.map { [$0] } ?? []
        refreshKeyStatus()
    }

    private func refreshKeyStatus() {
        keySaved = (try? currentCredentials?.exists()) == true
    }

    private func updateKey(removing: Bool) {
        guard let currentCredentials else { return }
        do {
            if removing { try currentCredentials.remove() }
            else { try currentCredentials.save(keyInput.trimmingCharacters(in: .whitespacesAndNewlines)) }
            keyInput = ""
            feedback = nil
            refreshKeyStatus()
        } catch {
            feedback = .issue((error as? LocalAIError) ?? .keychain)
        }
    }

    private func check() {
        guard let enteredPort else { feedback = .invalidPort; return }
        feedback = .checking
        probe = Probe(provider: preferences.provider, port: enteredPort)
    }

    private func loadModels(_ request: Probe) async {
        guard preferences.provider == request.provider else { return }
        defer { if probe == request, !Task.isCancelled { probe = nil } }
        do {
            let client = try preferences.client(port: request.port)
            let loaded = try await client.localModels()
            try Task.checkCancellation()
            guard probe == request, preferences.provider == request.provider else { return }
            preferences.savePort(request.port, availableModels: loaded)
            models = loaded
            portText = String(request.port)
            feedback = loaded.isEmpty ? .noModels : .ready
        } catch {
            guard !Task.isCancelled, probe == request else { return }
            feedback = .issue((error as? LocalAIError) ?? .invalidResponse)
        }
    }

    private func text(_ key: LocalAIString) -> String { key.text(language) }
}
