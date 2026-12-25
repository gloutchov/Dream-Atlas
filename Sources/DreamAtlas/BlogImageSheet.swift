import DreamAtlasAI
import DreamAtlasCore
import SwiftUI
import UniformTypeIdentifiers

struct BlogImageSheet: View {
    private struct ReferenceImport: Identifiable {
        let id = UUID()
        let urls: [URL]
    }

    let language: InterfaceLanguage
    let file: URL?
    let saved: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var session: BlogImageSession
    @State private var choosingReferences = false
    @State private var sending: UUID?
    @State private var referenceImport: ReferenceImport?

    init(journal: JournalSession, source: DreamEntry, language: InterfaceLanguage, images: OpenAIImagePreferences,
         selection: OpenAIImagePreferences.Selection?, file: URL?, saved: @escaping () -> Void) {
        self.language = language
        self.file = file
        self.saved = saved
        _session = State(initialValue: BlogImageSession(journal: journal, source: source, language: language,
                                                       images: images, selection: selection))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text(text(heading)).font(.title2.bold())
                Text(session.storyTitle).foregroundStyle(.secondary).lineLimit(2)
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
        .task { if let file { await session.importImage(file) } }
        .task(id: referenceImport?.id) { if let referenceImport { await session.addReferences(referenceImport.urls) } }
        .task(id: sending) { if sending != nil { await session.send() } }
    }

    private var heading: ImageGenerationString {
        switch session.phase {
        case .reviewing: .reviewTitle
        case .preview: .result
        default: file == nil ? .settings : .upload
        }
    }

    @ViewBuilder private var content: some View {
        switch session.phase {
        case .importing:
            ProgressView(text(.importing))
        case .editing:
            if file == nil { editor }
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
                        Text(text(.reference(index + 1))).fontWeight(.medium)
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
                .accessibilityIdentifier("blog-image-prompt")
            HStack {
                Text(text(.references)).font(.headline)
                Spacer()
                Button(text(.addReferences)) { choosingReferences = true }
                    .disabled(session.isAddingReferences || session.references.count >= session.limits.referenceCount)
            }
            if session.isAddingReferences { ProgressView(text(.importing)) }
            ForEach($session.references) { $reference in
                if let index = session.references.firstIndex(where: { $0.id == reference.id }) {
                    HStack(alignment: .top, spacing: 12) {
                        thumbnail(reference, number: index + 1)
                        VStack(alignment: .leading) {
                            Text(text(.reference(index + 1))).fontWeight(.medium)
                            TextField(text(.comment), text: $reference.comment, axis: .vertical).lineLimit(2...4)
                        }
                        Button(text(.remove), systemImage: "xmark.circle") {
                            let id = reference.id
                            session.references.removeAll { $0.id == id }
                        }
                        .labelStyle(.iconOnly)
                        .help(text(.remove))
                    }
                    .disabled(session.isAddingReferences)
                }
            }
        }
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
                    .accessibilityIdentifier("blog-image-caption")
            }
            Spacer(minLength: 8)
            switch session.phase {
            case .importing:
                Button(text(.cancel)) { dismiss() }.keyboardShortcut(.cancelAction)
            case .editing:
                Button(text(.close)) { dismiss() }.keyboardShortcut(.cancelAction)
                if file == nil {
                    Button(text(.review), action: session.review)
                        .disabled(session.isAddingReferences)
                        .accessibilityIdentifier("blog-image-review")
                }
            case .reviewing:
                Button(text(.back), action: session.back).keyboardShortcut(.cancelAction)
                Button(text(.send)) { sending = UUID() }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("blog-image-send")
            case .generating:
                Button(text(.stop)) { sending = nil }.keyboardShortcut(.cancelAction)
            case .preview:
                Button(text(.cancel)) { dismiss() }.keyboardShortcut(.cancelAction)
                Button(text(.save)) {
                    guard session.save() else { return }
                    saved()
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("blog-image-save")
            }
        }
    }

    private func text(_ string: ImageGenerationString) -> String { string.text(language) }
}
