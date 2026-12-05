import DreamAtlasCore
import SwiftUI

enum StoryEditRequest: Identifiable {
    case link(NSRange, String)
    case note(StoryNote?, Int)
    case caption(DreamImage)

    var id: StoryString { title }

    var title: StoryString {
        switch self {
        case .link: .link
        case let .note(existing, _): existing == nil ? .addNote : .editNote
        case .caption: .caption
        }
    }

    var input: String {
        switch self {
        case let .link(_, address): address
        case let .note(note, _): note?.text ?? ""
        case let .caption(image): image.caption
        }
    }
}

struct StoryEditSheet: View {
    let request: StoryEditRequest
    let language: InterfaceLanguage
    let apply: (String) throws -> Void

    @Environment(\.dismiss) private var dismiss
    @FocusState private var inputFocused: Bool
    @State private var value: String
    @State private var issue: JournalError?

    init(request: StoryEditRequest, language: InterfaceLanguage, apply: @escaping (String) throws -> Void) {
        self.request = request
        self.language = language
        self.apply = apply
        _value = State(initialValue: request.input)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(request.title.text(in: language)).font(.headline)
            switch request {
            case .link:
                TextField(StoryString.address.text(in: language), text: $value).focused($inputFocused)
            case .caption:
                TextField(InterfaceString.caption.text(in: language), text: $value).focused($inputFocused)
            case .note:
                TextEditor(text: $value)
                    .accessibilityLabel(request.title.text(in: language))
                    .focused($inputFocused)
                    .frame(height: 130)
                    .border(.quaternary)
            }
            if let issue {
                Label(InterfaceString(error: issue).text(in: language), systemImage: "exclamationmark.circle")
                    .foregroundStyle(.red)
            }
            HStack {
                Spacer()
                Button(InterfaceString.cancel.text(in: language), action: { dismiss() }).keyboardShortcut(.cancelAction)
                Button(StoryString.done.text(in: language), action: submit).keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(minWidth: 350)
        .onAppear { inputFocused = true }
    }

    private func submit() {
        do {
            try apply(value)
            dismiss()
        } catch {
            issue = (error as? JournalError) ?? .invalidStory
        }
    }
}
