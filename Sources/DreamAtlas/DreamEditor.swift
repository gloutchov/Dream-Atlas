import DreamAtlasCore
import SwiftUI

struct DreamEditor: View {
    @Binding var draft: DreamDraft
    let language: InterfaceLanguage
    let hasChanges: Bool
    let issue: JournalError?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            TextField(text(.title), text: $draft.title)
                .font(.title2)
                .accessibilityLabel(text(.title))
            DatePicker(text(.date), selection: $draft.date, displayedComponents: .date)
                .datePickerStyle(.field)
                .environment(\.calendar, DreamDay.calendar)
                .environment(\.timeZone, .gmt)

            VStack(alignment: .leading, spacing: 6) {
                Text(text(.body)).font(.headline)
                TextEditor(text: $draft.body)
                    .accessibilityLabel(text(.body))
                    .border(.quaternary)
            }

            if let issue {
                Label(text(InterfaceString(error: issue)), systemImage: "exclamationmark.circle")
                    .foregroundStyle(.red)
            } else if hasChanges {
                Text(text(.changed)).foregroundStyle(.secondary)
            }
        }
        .padding(22)
        .frame(minWidth: 350, minHeight: 290)
    }

    private func text(_ string: InterfaceString) -> String { string.text(in: language) }
}
