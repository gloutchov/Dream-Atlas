import DreamAtlasAI
import DreamAtlasCore
import SwiftUI

struct OllamaSettingsView: View {
    let language: InterfaceLanguage
    @Environment(OllamaPreferences.self) private var preferences
    @State private var portText = ""
    @State private var models = [String]()
    @State private var probePort: Int?
    @State private var feedback: OllamaString?

    var body: some View {
        @Bindable var preferences = preferences
        Form {
            Toggle(text(.enabled), isOn: $preferences.enabled)
            Text(text(.cloudRequired)).foregroundStyle(.secondary)
            TextField(text(.port), text: $portText)
                .monospacedDigit()
                .disabled(probePort != nil)
            Button(text(.check), action: check)
                .disabled(probePort != nil)
            Picker(text(.model), selection: $preferences.model) {
                Text(text(.chooseModel)).tag(nil as String?)
                ForEach(models, id: \.self) { model in Text(verbatim: model).tag(Optional(model)) }
            }
            .disabled(models.isEmpty || probePort != nil)
            if let feedback { Text(text(feedback)).fixedSize(horizontal: false, vertical: true) }
        }
        .formStyle(.grouped)
        .onAppear {
            portText = String(preferences.port)
            if models.isEmpty, let model = preferences.model { models = [model] }
        }
        .task(id: probePort) {
            guard let port = probePort else { return }
            await loadModels(port: port)
        }
        .onDisappear {
            if probePort != nil { feedback = nil }
            probePort = nil
        }
    }

    private func check() {
        guard let port = Int(portText.trimmingCharacters(in: .whitespacesAndNewlines)),
              OllamaLimits.validPort(port) else {
            feedback = .invalidPort
            return
        }
        feedback = .checking
        probePort = port
    }

    private func loadModels(port: Int) async {
        defer { if !Task.isCancelled { probePort = nil } }
        do {
            let loaded = try await OllamaClient(port: port, limits: preferences.limits).localModels()
            try Task.checkCancellation()
            preferences.savePort(port, availableModels: loaded)
            models = loaded
            portText = String(port)
            feedback = loaded.isEmpty ? .noModels : .ready
        } catch {
            guard !Task.isCancelled else { return }
            feedback = .issue((error as? OllamaError) ?? .invalidResponse)
        }
    }

    private func text(_ key: OllamaString) -> String { key.text(language) }
}
