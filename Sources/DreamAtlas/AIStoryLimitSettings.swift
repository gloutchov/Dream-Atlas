import DreamAtlasCore
import SwiftUI

struct AIStoryLimitSettings: View {
    let language: InterfaceLanguage
    let preference: AIStoryLimitPreference
    @State private var input = ""

    private var allowed: ClosedRange<Int> { LocalAILimits.storyByteRange }

    private var value: Int? {
        guard let value = Int(input.trimmingCharacters(in: .whitespacesAndNewlines)), allowed.contains(value) else {
            return nil
        }
        return value
    }

    var body: some View {
        Section {
            TextField(text(.textLimit), text: $input)
                .monospacedDigit()
                .accessibilityHint(text(.range(allowed.lowerBound, allowed.upperBound)))
            HStack {
                Text(text(.range(allowed.lowerBound, allowed.upperBound)))
                    .foregroundStyle(value == nil ? .red : .secondary)
                Spacer()
                Button(text(.reset)) {
                    preference.reset()
                    loadValue()
                }
                Button(text(.save), action: save)
                    .disabled(value == nil || value == preference.bytes)
            }
        }
        .onAppear(perform: loadValue)
        .onChange(of: preference.bytes) { _, _ in loadValue() }
    }

    private func save() {
        guard let value else { return }
        preference.save(value)
        loadValue()
    }

    private func loadValue() { input = String(preference.bytes) }
    private func text(_ key: AISettingsString) -> String { key.text(language) }
}
