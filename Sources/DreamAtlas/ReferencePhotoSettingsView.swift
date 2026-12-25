import DreamAtlasCore
import DreamAtlasStorage
import SwiftUI

struct ReferencePhotoSettingsView: View {
    private struct Edit: Identifiable {
        let id = UUID()
        let photo: ReferencePhoto?
    }

    let language: InterfaceLanguage
    let library: ReferencePhotoLibrary?
    @State private var entries: [ReferencePhotoLibrary.Entry] = []
    @State private var edit: Edit?
    @State private var removal: ReferencePhotoLibrary.Entry?
    @State private var issue: ReferencePhotoLibraryError?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(text(.title)).font(.headline)
                Spacer()
                Button(text(.add), systemImage: "plus") { edit = Edit(photo: nil) }
                    .disabled(library == nil)
                    .accessibilityIdentifier("reference-photo-add")
            }
            if let issue {
                Label(text(.issue(issue)), systemImage: "exclamationmark.circle").foregroundStyle(.red)
            }
            if entries.isEmpty && issue == nil {
                ContentUnavailableView(text(.empty), systemImage: "photo.on.rectangle")
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(entries) { entry in row(entry) }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(18)
        .task(id: library.map(ObjectIdentifier.init)) { reload() }
        .sheet(item: $edit) { edit in
            if let library {
                ReferencePhotoEditSheet(language: language, library: library, original: edit.photo, didSave: reload)
            }
        }
        .alert(text(.confirmRemoval), isPresented: Binding(get: { removal != nil }, set: { if !$0 { removal = nil } }),
               presenting: removal) { entry in
            Button(text(.remove), role: .destructive) { delete(entry) }
            Button(text(.cancel), role: .cancel) {}
        } message: { entry in
            if let photo = entry.photo {
                Text(verbatim: "\(photo.name)\n\n\(text(.removalDetail))")
            } else {
                Text(text(.removalDetail))
            }
        }
    }

    private func row(_ entry: ReferencePhotoLibrary.Entry) -> some View {
        HStack(spacing: 10) {
            ReferencePhotoThumbnail(data: entry.photo?.data)
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: entry.photo?.name ?? text(.damaged)).fontWeight(.medium)
                if let comment = entry.photo?.comment, !comment.isEmpty {
                    Text(verbatim: comment).foregroundStyle(.secondary).lineLimit(2)
                }
            }
            Spacer()
            if let photo = entry.photo {
                Button(text(.edit), systemImage: "pencil") { edit = Edit(photo: photo) }
                    .labelStyle(.iconOnly)
                    .help(text(.edit))
                    .accessibilityIdentifier("reference-photo-edit")
            }
            Button(text(.remove), systemImage: "trash") { removal = entry }
                .labelStyle(.iconOnly)
                .help(text(.remove))
                .accessibilityIdentifier("reference-photo-remove")
        }
        .padding(.vertical, 3)
    }

    private func reload() {
        do {
            guard let library else { throw ReferencePhotoLibraryError.unavailable }
            entries = try library.entries()
            issue = nil
        } catch {
            entries = []
            issue = (error as? ReferencePhotoLibraryError) ?? .unavailable
        }
    }

    private func delete(_ entry: ReferencePhotoLibrary.Entry) {
        do {
            try library?.remove(entry)
            reload()
        } catch {
            reload()
            issue = (error as? ReferencePhotoLibraryError) ?? .unavailable
        }
    }

    private func text(_ string: ReferencePhotoString) -> String { string.text(language) }
}

struct ReferencePhotoThumbnail: View {
    let data: Data?

    var body: some View {
        Group {
            if let data, let image = NSImage(data: data) {
                Image(nsImage: image).resizable().scaledToFit()
            } else {
                Image(systemName: "photo").foregroundStyle(.secondary)
            }
        }
        .frame(width: 62, height: 48)
        .accessibilityHidden(true)
    }
}
