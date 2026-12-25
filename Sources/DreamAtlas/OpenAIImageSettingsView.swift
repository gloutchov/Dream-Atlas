import DreamAtlasAI
import DreamAtlasCore
import SwiftUI

struct OpenAIImageSettingsView: View {
    @Bindable var preferences: OpenAIImagePreferences
    let keySaved: Bool
    let language: InterfaceLanguage
    @State private var probe: UUID?
    @State private var feedback: ImageGenerationString?

    var body: some View {
        Section(text(.settings)) {
            Toggle(text(.enable), isOn: $preferences.enabled)
            Button(text(.loadModels)) { feedback = nil; probe = UUID() }
                .disabled(!keySaved || probe != nil)
            Picker(text(.model), selection: $preferences.model) {
                Text(RemoteAIString.chooseModel.text(language)).tag(nil as String?)
                ForEach(preferences.availableModels, id: \.self) { Text(verbatim: $0).tag(Optional($0)) }
            }
            .disabled(!keySaved || preferences.availableModels.isEmpty || probe != nil)
            if probe != nil { ProgressView(RemoteAIString.verifying.text(language)) }
            if let feedback { Text(text(feedback)).fixedSize(horizontal: false, vertical: true) }
        }
        .task(id: probe) {
            guard let probe else { return }
            defer { if self.probe == probe { self.probe = nil } }
            do {
                let models = try await preferences.refreshCatalog()
                guard !Task.isCancelled, self.probe == probe else { return }
                feedback = models.isEmpty ? .noModels : .modelsLoaded
            } catch is CancellationError {} catch {
                guard !Task.isCancelled, self.probe == probe else { return }
                feedback = .remote((error as? RemoteAIError) ?? .unavailable)
            }
        }
    }

    private func text(_ string: ImageGenerationString) -> String { string.text(language) }
}
