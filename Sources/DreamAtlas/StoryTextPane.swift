import DreamAtlasCore
import DreamAtlasDocument
import SwiftUI

struct StoryTextPane: NSViewRepresentable {
    let controller: StoryTextController
    let draft: DreamDraft
    let editable: Bool
    let label: String

    func makeNSView(context: Context) -> NSScrollView {
        controller.makeView(draft: draft, editable: editable, label: label)
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        controller.setEditable(editable, label: label)
    }
}

struct StoryNotesView: View {
    let notes: [StoryNote]
    let language: InterfaceLanguage
    var edit: ((StoryNote) -> Void)?

    var body: some View {
        if !notes.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(StoryString.notes.text(in: language)).font(.headline).accessibilityAddTraits(.isHeader)
                ForEach(Array(notes.enumerated()), id: \.element.id) { index, note in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text((index + 1).formatted() + ".").monospacedDigit()
                        Text(note.text).frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                        if let edit {
                            let title = StoryString.editNote.text(in: language) + " " + (index + 1).formatted()
                            Button(title, systemImage: "pencil") { edit(note) }
                                .labelStyle(.iconOnly)
                                .help(title)
                        }
                    }
                }
            }
        }
    }
}
