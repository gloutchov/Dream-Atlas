import DreamAtlasCore
import DreamAtlasDocument
import SwiftUI

struct DreamReader: View {
    let dream: DreamDraft
    let language: InterfaceLanguage
    let issue: JournalError?

    @State private var controller: StoryTextController
    @Environment(\.locale) private var locale

    init(dream: DreamDraft, language: InterfaceLanguage, limits: StoryLimits, issue: JournalError?) {
        self.dream = dream
        self.language = language
        self.issue = issue
        _controller = State(initialValue: StoryTextController(limits: limits))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let issue {
                Label(text(InterfaceString(error: issue)), systemImage: "exclamationmark.circle")
                    .foregroundStyle(.red)
            }
            Text(dream.title)
                .font(.largeTitle.bold())
                .textSelection(.enabled)
                .accessibilityAddTraits(.isHeader)
            Text(DreamDay.formatted(dream.date, locale: locale)).foregroundStyle(.secondary)
            StoryTextPane(controller: controller, draft: dream, editable: false, label: text(.body))
                .frame(minHeight: 200)
                .background(.background, in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.quaternary).allowsHitTesting(false))
            let tags = dream.tagEdits.tags(in: dream.body).sorted()
            if !tags.isEmpty {
                Text(tags.map { "#" + $0 }.joined(separator: "  "))
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
            if !dream.story.notes.isEmpty {
                ScrollView {
                    StoryNotesView(notes: dream.story.notes, language: language)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 140)
            }
        }
        .padding(22)
        .frame(minWidth: 350, minHeight: 290)
    }

    private func text(_ string: InterfaceString) -> String { string.text(in: language) }
}
