import DreamAtlasCore
import DreamAtlasStorage
import SwiftUI

struct ReferencePhotoPicker: View {
    let library: ReferencePhotoLibrary
    let session: ImageGenerationSession
    let language: InterfaceLanguage
    @State private var expanded = false
    @State private var photos: [ReferencePhoto] = []
    @State private var issue: ReferencePhotoLibraryError?

    var body: some View {
        DisclosureGroup(text(.choose), isExpanded: $expanded) {
            if let issue {
                Label(text(.issue(issue)), systemImage: "exclamationmark.circle").foregroundStyle(.red)
            } else if photos.isEmpty {
                Text(text(.emptyPicker)).foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(photos) { photo in row(photo) }
                }
                .padding(.vertical, 6)
            }
        }
        .accessibilityIdentifier("reference-photo-picker")
        .onChange(of: expanded) { _, isExpanded in if isExpanded { reload() } }
        .onChange(of: session.issue?.isStaleReference) { _, stale in if stale == true && expanded { reload() } }
    }

    private func row(_ photo: ReferencePhoto) -> some View {
        let attached = session.containsLibraryPhoto(photo.id)
        return HStack(spacing: 10) {
            ReferencePhotoThumbnail(data: photo.data)
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: photo.name).fontWeight(.medium)
                if !photo.comment.isEmpty { Text(verbatim: photo.comment).foregroundStyle(.secondary).lineLimit(2) }
            }
            Spacer()
            Button(text(attached ? .added : .usePhoto)) { session.addLibraryPhoto(photo) }
                .disabled(attached || session.isAddingReferences || session.references.count >= session.limits.referenceCount)
                .accessibilityIdentifier("reference-photo-attach")
        }
    }

    private func reload() {
        do {
            photos = try library.entries().compactMap(\.photo)
            issue = nil
        } catch {
            issue = (error as? ReferencePhotoLibraryError) ?? .unavailable
        }
    }

    private func text(_ string: ReferencePhotoString) -> String { string.text(language) }
}

private extension ImageGenerationString {
    var isStaleReference: Bool {
        if case .library(.changed) = self { return true }
        return false
    }
}
