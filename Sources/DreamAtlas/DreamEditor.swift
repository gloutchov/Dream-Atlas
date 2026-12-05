import DreamAtlasCore
import DreamAtlasDocument
import SwiftUI
import UniformTypeIdentifiers

struct DreamEditor: View {
    private struct ImageRequest: Equatable {
        let url: URL
        let location: Int
    }

    @Binding var draft: DreamDraft
    let language: InterfaceLanguage
    let limits: JournalLimits
    let hasChanges: Bool
    let issue: JournalError?

    @State private var controller: StoryTextController
    @State private var selection = StorySelection()
    @State private var dialog: StoryEditRequest?
    @State private var choosingImage = false
    @State private var imageLocation = 0
    @State private var imageRequest: ImageRequest?
    @State private var importIssue: JournalError?

    init(draft: Binding<DreamDraft>, language: InterfaceLanguage, limits: JournalLimits,
         hasChanges: Bool, issue: JournalError?) {
        _draft = draft
        self.language = language
        self.limits = limits
        self.hasChanges = hasChanges
        self.issue = issue
        _controller = State(initialValue: StoryTextController(limits: limits.story))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let issue {
                message(issue).padding([.top, .horizontal], 22)
            } else if hasChanges {
                Text(text(.changed)).foregroundStyle(.secondary).padding([.top, .horizontal], 22)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    TextField(text(.title), text: $draft.title)
                        .font(.title2)
                        .accessibilityLabel(text(.title))
                    DatePicker(text(.date), selection: $draft.date, displayedComponents: .date)
                        .datePickerStyle(.field)
                        .environment(\.calendar, DreamDay.calendar)
                        .environment(\.timeZone, .gmt)
                    StoryToolbar(
                        controller: controller, selection: selection, size: limits.story.defaultFontSize,
                        images: draft.images, story: draft.story,
                        canInsertImage: draft.images.count < limits.images.count && imageRequest == nil,
                        canInsertNote: draft.story.notes.count < limits.story.noteCount, language: language,
                        addImage: {
                            imageLocation = controller.selection.range.location
                            choosingImage = true
                        },
                        editCaption: { dialog = .caption($0) },
                        addNote: { dialog = .note(nil, controller.selection.range.location) },
                        editLink: {
                            let selected = controller.selection
                            dialog = .link(selected.range, selected.style.link ?? "")
                        }
                    )
                    .disabled(imageRequest != nil)
                    StoryTextPane(controller: controller, draft: draft, editable: imageRequest == nil, label: text(.body))
                        .frame(height: 300)
                        .background(.background, in: RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.quaternary).allowsHitTesting(false))
                    if imageRequest != nil {
                        ProgressView(text(.importingImage)).controlSize(.small)
                    }
                    if let importIssue { message(importIssue) }
                    StoryNotesView(notes: draft.story.notes, language: language) { note in
                        dialog = .note(note, controller.selection.range.location)
                    }
                    Divider()
                    DreamTagsEditor(edits: $draft.tagEdits, story: draft.body, limit: limits.tagEditsPerDream,
                                    language: language)
                }
                .padding(22)
            }
        }
        .frame(minWidth: 350, minHeight: 290)
        .onAppear {
            controller.changed = { story, images in
                var edited = draft
                edited.richStory = story
                edited.body = story.plainText
                edited.images = images
                draft = edited
            }
            controller.selectionChanged = { selection = $0 }
        }
        .onDisappear {
            controller.changed = nil
            controller.selectionChanged = nil
        }
        .fileImporter(isPresented: $choosingImage, allowedContentTypes: [.jpeg, .png]) { result in
            switch result {
            case let .success(url): imageRequest = ImageRequest(url: url, location: imageLocation)
            case .failure: importIssue = .imageUnreadable
            }
        }
        .task(id: imageRequest) {
            if let imageRequest { await importImage(imageRequest) }
        }
        .sheet(item: $dialog) { request in
            StoryEditSheet(request: request, language: language) { input in
                try apply(input, to: request)
            }
        }
    }

    private func importImage(_ request: ImageRequest) async {
        importIssue = nil
        let imageLimits = limits.images
        let operation = Task.detached(priority: .userInitiated) {
            try Task.checkCancellation()
            return try DreamImageImporter.load(from: request.url, limits: imageLimits)
        }
        let result = await withTaskCancellationHandler {
            await operation.result
        } onCancel: {
            operation.cancel()
        }
        guard !Task.isCancelled else { return }
        imageRequest = nil
        switch result {
        case let .success(image):
            guard draft.images.count < imageLimits.count else { importIssue = .tooManyImages; return }
            // The input remains read-only until SwiftUI has applied the new import state.
            controller.setEditable(true, label: text(.body))
            controller.insertImage(image, at: request.location)
        case let .failure(error): importIssue = (error as? JournalError) ?? .imageUnreadable
        }
    }

    private func apply(_ value: String, to request: StoryEditRequest) throws {
        switch request {
        case let .link(range, _): try controller.setLink(value, in: range)
        case let .note(existing, location):
            guard !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  value.utf8.count <= limits.story.noteBytes else { throw JournalError.invalidNote }
            guard existing != nil || draft.story.notes.count < limits.story.noteCount else { throw JournalError.tooManyNotes }
            controller.setNote(StoryNote(id: existing?.id ?? UUID(), text: value), at: location)
        case var .caption(image):
            guard value.unicodeScalars.count <= limits.images.captionCharacters else { throw JournalError.captionTooLong }
            image.caption = value
            controller.updateImage(image)
        }
    }

    private func message(_ issue: JournalError) -> some View {
        Label(text(InterfaceString(error: issue)), systemImage: "exclamationmark.circle").foregroundStyle(.red)
    }

    private func text(_ string: InterfaceString) -> String { string.text(in: language) }
}
