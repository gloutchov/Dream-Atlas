import DreamAtlasCore
import SwiftUI

struct DreamEditor: View {
    @Binding var draft: DreamDraft
    let language: InterfaceLanguage
    let limits: JournalLimits
    let hasChanges: Bool
    let issue: JournalError?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let issue {
                Label(text(InterfaceString(error: issue)), systemImage: "exclamationmark.circle")
                    .foregroundStyle(.red)
                    .padding([.top, .horizontal], 22)
            } else if hasChanges {
                Text(text(.changed)).foregroundStyle(.secondary).padding([.top, .horizontal], 22)
            }
            ScrollView {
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
                            .frame(height: 230)
                            .border(.quaternary)
                    }
                    Divider()
                    DreamTagsEditor(edits: $draft.tagEdits, story: draft.body, limit: limits.tagEditsPerDream,
                                    language: language)
                    Divider()
                    DreamImagesEditor(images: $draft.images, limits: limits.images, language: language)
                }
                .padding(22)
            }
        }
        .frame(minWidth: 350, minHeight: 290)
    }

    private func text(_ string: InterfaceString) -> String { string.text(in: language) }
}
