import DreamAtlasCore
import SwiftUI
import UniformTypeIdentifiers

struct DreamImagesEditor: View {
    @Binding var images: [DreamImage]
    let limits: ImageLimits
    let language: InterfaceLanguage

    @State private var choosingFile = false
    @State private var selectedFile: URL?
    @State private var imageToRemove: UUID?
    @State private var issue: JournalError?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(text(.images)).font(.headline)
                Spacer()
                if selectedFile != nil {
                    ProgressView().controlSize(.small).accessibilityLabel(text(.importingImage))
                }
                Button(text(.addImage), systemImage: "photo.badge.plus") { choosingFile = true }
                    .disabled(selectedFile != nil || images.count >= limits.count)
                    .help(text(images.count >= limits.count ? .tooManyImages : .addImage))
            }
            if let issue {
                Label(text(InterfaceString(error: issue)), systemImage: "exclamationmark.circle").foregroundStyle(.red)
            }
            ForEach($images) { $image in
                VStack(alignment: .leading, spacing: 8) {
                    DreamImagePreview(data: image.data, caption: image.caption, language: language)
                    HStack {
                        TextField(text(.caption), text: $image.caption)
                            .accessibilityLabel(text(.caption))
                        Button(text(.removeImage), systemImage: "trash", role: .destructive) {
                            imageToRemove = image.id
                        }
                        .labelStyle(.iconOnly)
                        .help(text(.removeImage))
                    }
                }
            }
        }
        .fileImporter(isPresented: $choosingFile, allowedContentTypes: [.jpeg, .png]) { result in
            switch result {
            case let .success(url): selectedFile = url
            case .failure: issue = .imageUnreadable
            }
        }
        .task(id: selectedFile) {
            if let selectedFile { await importImage(selectedFile) }
        }
        .confirmationDialog(text(.removeImageTitle), isPresented: removalPresented, titleVisibility: .visible,
                            presenting: imageToRemove) { id in
            Button(text(.removeImage), role: .destructive) {
                images.removeAll { $0.id == id }
                self.imageToRemove = nil
                issue = nil
            }
            Button(text(.cancel), role: .cancel) { imageToRemove = nil }
        }
    }

    private var removalPresented: Binding<Bool> {
        Binding(get: { imageToRemove != nil }, set: { if !$0 { imageToRemove = nil } })
    }

    private func importImage(_ url: URL) async {
        issue = nil
        let limits = limits
        let operation = Task.detached(priority: .userInitiated) {
            try Task.checkCancellation()
            return try DreamImageImporter.load(from: url, limits: limits)
        }
        let result = await withTaskCancellationHandler {
            await operation.result
        } onCancel: {
            operation.cancel()
        }
        guard !Task.isCancelled else { return }
        selectedFile = nil
        switch result {
        case let .success(image):
            guard images.count < limits.count else { issue = .tooManyImages; return }
            images.append(image)
        case let .failure(error):
            issue = (error as? JournalError) ?? .imageUnreadable
        }
    }

    private func text(_ string: InterfaceString) -> String { string.text(in: language) }
}

private struct DreamImagePreview: View {
    let data: Data
    let caption: String
    let language: InterfaceLanguage
    @State private var preview: NSImage?

    var body: some View {
        Group {
            if let preview {
                Image(nsImage: preview)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 240)
                    .accessibilityLabel(caption.isEmpty ? InterfaceString.image.text(in: language) : caption)
            } else {
                Label(InterfaceString.invalidImage.text(in: language), systemImage: "photo")
            }
        }
        .task { preview = NSImage(data: data) }
    }

}
