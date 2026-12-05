import DreamAtlasCore
import SwiftUI

struct DreamTagsEditor: View {
    @Binding var edits: DreamTagEdits
    let story: String
    let limit: Int
    let language: InterfaceLanguage

    @State private var input = ""
    @State private var issue: JournalError?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(text(.tags)).font(.headline)
            HStack {
                TextField(text(.tagName), text: $input)
                    .accessibilityLabel(text(.tagName))
                    .onSubmit(add)
                Button(text(.addTag), systemImage: "plus", action: add)
                    .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            let tags = edits.tags(in: story).sorted()
            if !tags.isEmpty {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 135), alignment: .leading)], alignment: .leading) {
                    ForEach(tags, id: \.self) { tag in
                        HStack(spacing: 5) {
                            Text("#" + tag).lineLimit(1).help("#" + tag)
                            Button(text(.removeTag) + " #" + tag, systemImage: "xmark.circle") {
                                change { try $0.remove(tag, in: story, limit: limit) }
                            }
                            .labelStyle(.iconOnly)
                            .buttonStyle(.borderless)
                            .help(text(.removeTag) + " #" + tag)
                        }
                    }
                }
            }
            if let issue {
                Label(text(InterfaceString(error: issue)), systemImage: "exclamationmark.circle").foregroundStyle(.red)
            }
        }
    }

    private func add() {
        if change({ try $0.add(input, in: story, limit: limit) }) { input = "" }
    }

    @discardableResult
    private func change(_ update: (inout DreamTagEdits) throws -> Void) -> Bool {
        do {
            var updated = edits
            try update(&updated)
            edits = updated
            issue = nil
            return true
        } catch {
            issue = (error as? JournalError) ?? .invalidTag
            return false
        }
    }

    private func text(_ string: InterfaceString) -> String { string.text(in: language) }
}
