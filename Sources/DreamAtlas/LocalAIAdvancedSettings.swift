import DreamAtlasCore
import SwiftUI

struct LocalAIAdvancedSettings: View {
    let language: InterfaceLanguage
    let preferences: LocalAIPreferences
    @State private var temperature = ""
    @State private var context = ""
    @State private var output = ""
    @State private var timeout = ""

    private var supportsContext: Bool { preferences.provider.supportsRequestContext }

    private var value: LocalAIGenerationOptions? {
        guard let temperature = Double(temperature.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")),
            let output = Int(output), let timeout = Int(timeout) else { return nil }

        let context = context.trimmingCharacters(in: .whitespacesAndNewlines)
        let contextTokens = supportsContext ? Int(context) : nil
        guard !supportsContext || context.isEmpty || contextTokens != nil else { return nil }

        let options = LocalAIGenerationOptions(temperature: temperature, contextTokens: contextTokens,
                                               outputTokens: output, timeoutSeconds: timeout)
        return options.isValid ? options : nil
    }

    var body: some View {
        Section {
            DisclosureGroup(text(.advanced)) {
                TextField(text(.temperature), text: $temperature)
                    .monospacedDigit()
                integerField(.outputTokens, input: $output, allowed: LocalAIGenerationOptions.outputRange)
                integerField(.timeout, input: $timeout, allowed: LocalAIGenerationOptions.timeoutRange)
                if supportsContext {
                    integerField(.context, input: $context, allowed: LocalAIGenerationOptions.contextRange,
                                 prompt: Text(text(.automatic)))
                } else {
                    Text(text(.serverContext)).foregroundStyle(.secondary)
                }
                HStack {
                    if value == nil { Text(text(.invalid)).foregroundStyle(.red) }
                    Spacer()
                    Button(text(.reset)) {
                        preferences.resetGeneration()
                        loadValues()
                    }
                    Button(text(.save)) {
                        if let value { preferences.saveGeneration(value) }
                    }
                    .disabled(value == nil || value == preferences.generation)
                }
            }
        }
        .onAppear(perform: loadValues)
        .onChange(of: preferences.provider) { _, _ in loadValues() }
        .onChange(of: preferences.generation) { _, _ in loadValues() }
    }

    private func integerField(_ label: AISettingsString, input: Binding<String>, allowed: ClosedRange<Int>,
                              prompt: Text? = nil) -> some View {
        let range = text(.range(allowed.lowerBound, allowed.upperBound))
        return TextField(text(label), text: input, prompt: prompt)
            .monospacedDigit()
            .help(range)
            .accessibilityHint(range)
    }

    private func loadValues() {
        let options = preferences.generation
        temperature = String(options.temperature).replacingOccurrences(of: ".", with: language == .italian ? "," : ".")
        context = options.contextTokens.map(String.init) ?? ""
        output = String(options.outputTokens)
        timeout = String(options.timeoutSeconds)
    }

    private func text(_ key: AISettingsString) -> String { key.text(language) }
}
