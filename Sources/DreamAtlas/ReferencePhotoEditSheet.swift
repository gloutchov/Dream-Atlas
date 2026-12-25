import DreamAtlasCore
import DreamAtlasStorage
import SwiftUI
import UniformTypeIdentifiers

struct ReferencePhotoEditSheet: View {
    let language: InterfaceLanguage
    let library: ReferencePhotoLibrary
    let original: ReferencePhoto?
    let didSave: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var comment: String
    @State private var image: DreamImage?
    @State private var choosing = false
    @State private var importing: URL?
    @State private var issue: ReferencePhotoLibraryError?
    @State private var importIssue: JournalError?

    init(language: InterfaceLanguage, library: ReferencePhotoLibrary, original: ReferencePhoto?, didSave: @escaping () -> Void) {
        self.language = language
        self.library = library
        self.original = original
        self.didSave = didSave
        _name = State(initialValue: original?.name ?? "")
        _comment = State(initialValue: original?.comment ?? "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(text(original == nil ? .add : .edit)).font(.headline)
            HStack {
                ReferencePhotoThumbnail(data: image?.data ?? original?.data)
                Button(text(image == nil && original == nil ? .importPhoto : .replace)) { choosing = true }
                    .disabled(importing != nil)
                    .accessibilityIdentifier("reference-photo-file")
                if importing != nil { ProgressView().controlSize(.small) }
            }
            TextField(text(.name), text: $name)
                .accessibilityIdentifier("reference-photo-name")
            TextField(text(.comment), text: $comment, axis: .vertical)
                .lineLimit(2...5)
                .accessibilityIdentifier("reference-photo-comment")
            if let issue {
                Label(text(.issue(issue)), systemImage: "exclamationmark.circle").foregroundStyle(.red)
            }
            if let importIssue {
                Label(InterfaceString(error: importIssue).text(in: language), systemImage: "exclamationmark.circle")
                    .foregroundStyle(.red)
            }
            HStack {
                Spacer()
                Button(text(.cancel)) { dismiss() }.keyboardShortcut(.cancelAction)
                Button(text(.save), action: save)
                    .keyboardShortcut(.defaultAction)
                    .disabled(importing != nil || (image == nil && original == nil) || name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityIdentifier("reference-photo-save")
            }
        }
        .padding(20)
        .frame(width: 420)
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.jpeg, .png]) { result in
            switch result {
            case let .success(url): importing = url
            case .failure: importIssue = .imageUnreadable
            }
        }
        .task(id: importing) { if let importing { await load(importing) } }
    }

    private func load(_ url: URL) async {
        importIssue = nil
        let limits = library.imageLimits
        let task = Task.detached(priority: .userInitiated) { try DreamImageImporter.load(from: url, limits: limits) }
        let result = await withTaskCancellationHandler { await task.result } onCancel: { task.cancel() }
        guard !Task.isCancelled else { return }
        importing = nil
        switch result {
        case let .success(image): self.image = image
        case let .failure(error): importIssue = (error as? JournalError) ?? .imageUnreadable
        }
    }

    private func save() {
        do {
            try library.save(name: name, comment: comment, image: image, replacing: original)
            didSave()
            dismiss()
        } catch {
            issue = (error as? ReferencePhotoLibraryError) ?? .unavailable
        }
    }

    private func text(_ string: ReferencePhotoString) -> String { string.text(language) }
}
