import DreamAtlasAI
import DreamAtlasCore
import DreamAtlasStorage
import SwiftUI
import UniformTypeIdentifiers

struct ImageGenerationSheet: View {
    private struct ReferenceImport: Identifiable {
        let id = UUID()
        let urls: [URL]
    }

    let language: InterfaceLanguage
    let storyTitle: String
    let library: ReferencePhotoLibrary?
    let insert: (DreamImage) throws -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var session: ImageGenerationSession
    @State private var choosingReferences = false
    @State private var sending: UUID?
    @State private var referenceImport: ReferenceImport?

    init(draft: DreamDraft, imageLimits: ImageLimits, language: InterfaceLanguage, images: OpenAIImagePreferences,
         selection: OpenAIImagePreferences.Selection, library: ReferencePhotoLibrary?, validateTarget: @escaping () throws -> Void,
         insert: @escaping (DreamImage) throws -> Void) {
        self.language = language
        storyTitle = draft.title
        self.library = library
        self.insert = insert
        _session = State(initialValue: ImageGenerationSession(draft: draft, imageLimits: imageLimits, language: language,
                                                              images: images, selection: selection, library: library,
                                                              validateTarget: validateTarget))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text(text(heading)).font(.title2.bold())
                if !storyTitle.isEmpty {
                    Text(storyTitle).foregroundStyle(.secondary).lineLimit(2)
                }
            }
            .padding(18)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) { content }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
            }
            Divider()
            if let issue = session.issue {
                Label(text(issue), systemImage: "exclamationmark.circle")
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
            }
            footer.padding(16)
        }
        .frame(minWidth: 550, idealWidth: 610, minHeight: 420, idealHeight: 540)
        .interactiveDismissDisabled(session.isBusy)
        .fileImporter(isPresented: $choosingReferences, allowedContentTypes: [.jpeg, .png], allowsMultipleSelection: true) { result in
            switch result {
            case let .success(urls): referenceImport = ReferenceImport(urls: urls)
            case .failure: session.reportPickerError()
            }
        }
        .task(id: referenceImport?.id) { if let referenceImport { await session.addReferences(referenceImport.urls) } }
        .task(id: sending) { if sending != nil { await session.send() } }
    }

    private var heading: ImageGenerationString {
        switch session.phase {
        case .reviewing: .reviewTitle
        case .preview: .result
        default: .settings
        }
    }

    @ViewBuilder private var content: some View {
        switch session.phase {
        case .editing:
            editor
        case let .reviewing(request):
            Text("OpenAI · \(OpenAIImageClient.host) · \(request.model)").font(.headline).textSelection(.enabled)
            Text(text(request.references.isEmpty ? .consent : .consentWithPhotos))
            Text(text(.prompt)).font(.headline)
            Text(verbatim: request.prompt).textSelection(.enabled)
            Text(text(.references)).font(.headline)
            if request.references.isEmpty { Text(text(.noReferences)).foregroundStyle(.secondary) }
            ForEach(Array(request.references.enumerated()), id: \.element.id) { index, reference in
                HStack(alignment: .top, spacing: 12) {
                    thumbnail(reference, number: index + 1)
                    VStack(alignment: .leading) {
                        Text(verbatim: referenceTitle(reference, number: index + 1)).fontWeight(.medium)
                        Text(verbatim: reference.comment).textSelection(.enabled)
                    }
                }
            }
        case .generating:
            ProgressView(text(.waiting))
            Text(text(.interruption)).foregroundStyle(.secondary)
        case let .preview(image):
            if let preview = NSImage(data: image.data) {
                Image(nsImage: preview).resizable().scaledToFit().frame(maxHeight: 400)
                    .accessibilityLabel(text(.result))
            }
        }
    }

    private var editor: some View {
        @Bindable var session = session
        return VStack(alignment: .leading, spacing: 10) {
            Text(text(.prompt)).font(.headline)
            TextEditor(text: $session.prompt)
                .frame(minHeight: 145)
                .accessibilityLabel(text(.prompt))
                .accessibilityIdentifier("image-generation-prompt")
            HStack {
                Text(text(.references)).font(.headline)
                Spacer()
                Button(text(.addReferences)) { choosingReferences = true }
                    .disabled(session.isAddingReferences || session.references.count >= session.limits.referenceCount)
            }
            if let library {
                ReferencePhotoPicker(library: library, session: session, language: language)
            }
            if session.isAddingReferences { ProgressView(text(.importing)) }
            ForEach($session.references) { $reference in
                if let index = session.references.firstIndex(where: { $0.id == reference.id }) {
                    HStack(alignment: .top, spacing: 12) {
                        thumbnail(reference, number: index + 1)
                        VStack(alignment: .leading) {
                            Text(verbatim: referenceTitle(reference, number: index + 1)).fontWeight(.medium)
                            TextField(text(.comment), text: $reference.comment, axis: .vertical).lineLimit(2...4)
                        }
                        Button(text(.remove), systemImage: "xmark.circle") {
                            session.removeReference(reference.id)
                        }
                        .labelStyle(.iconOnly)
                        .help(text(.remove))
                    }
                    .disabled(session.isAddingReferences)
                }
            }
        }
    }

    private func referenceTitle(_ reference: OpenAIImageReference, number: Int) -> String {
        let label = text(.reference(number))
        guard let name = session.libraryName(for: reference.id) else { return label }
        return "\(label) · \(name)"
    }

    private func thumbnail(_ reference: OpenAIImageReference, number: Int) -> some View {
        Group {
            if let preview = NSImage(data: reference.data) {
                Image(nsImage: preview).resizable().scaledToFit()
            }
        }
        .frame(width: 82, height: 62)
        .accessibilityLabel(text(.reference(number)))
    }

    private var footer: some View {
        @Bindable var session = session
        return HStack {
            if case .preview = session.phase {
                TextField(text(.caption), text: $session.caption)
                    .accessibilityIdentifier("image-generation-caption")
            }
            Spacer(minLength: 8)
            switch session.phase {
            case .editing:
                Button(text(.close)) { dismiss() }.keyboardShortcut(.cancelAction)
                Button(text(.review), action: session.review)
                    .disabled(session.isAddingReferences)
                    .accessibilityIdentifier("image-generation-review")
            case .reviewing:
                Button(text(.back), action: session.back).keyboardShortcut(.cancelAction)
                Button(text(.send)) { sending = UUID() }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("image-generation-send")
            case .generating:
                Button(text(.stop)) { sending = nil }.keyboardShortcut(.cancelAction)
            case .preview:
                Button(text(.cancel)) { dismiss() }.keyboardShortcut(.cancelAction)
                Button(text(.insert)) {
                    if session.accept(using: insert) { dismiss() }
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("image-generation-insert")
            }
        }
    }

    private func text(_ string: ImageGenerationString) -> String { string.text(language) }
}
