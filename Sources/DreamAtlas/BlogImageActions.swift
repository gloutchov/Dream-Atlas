import DreamAtlasAI
import DreamAtlasCore
import SwiftUI
import UniformTypeIdentifiers

struct BlogImageActions: View {
    private struct Operation: Identifiable {
        let source: DreamEntry
        let selection: OpenAIImagePreferences.Selection?
        let file: URL?
        var id: UUID { source.id }
    }

    let journal: JournalSession
    let composer: BlogComposer
    let language: InterfaceLanguage
    @Environment(RemoteAIPreferences.self) private var preferences
    @State private var chosenID: UUID?
    @State private var didChooseStory = false
    @State private var fileTarget: DreamEntry?
    @State private var choosingFile = false
    @State private var operation: Operation?
    @State private var feedback: ImageGenerationString?

    private var locale: Locale { Locale(identifier: language.rawValue) }
    private var dreams: [DreamSummary] { journal.dreams(archived: false) }

    private var targetID: UUID? {
        if didChooseStory { return dreams.first(where: { $0.id == chosenID })?.id }
        let included = dreams.lazy.filter { composer.includes($0.id) }.prefix(2)
        if included.count == 1 { return included.first?.id }
        return dreams.first(where: { $0.id == journal.selectedEntry?.id })?.id
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Picker(text(.story), selection: Binding(get: { targetID }, set: { id in
                    didChooseStory = true
                    chosenID = id
                    feedback = nil
                })) {
                    Text(text(.chooseStory)).tag(nil as UUID?)
                    ForEach(dreams) { dream in
                        Text("\(dream.title) · \(DreamDay.formatted(dream.date, locale: locale))").tag(Optional(dream.id))
                    }
                }
                .frame(maxWidth: 410)
                Button(text(.generate), action: generate).disabled(targetID == nil)
                    .accessibilityIdentifier("blog-generate-image")
                Button(text(.upload), action: upload).disabled(targetID == nil)
                    .accessibilityIdentifier("blog-upload-image")
                Spacer(minLength: 0)
            }
            if let feedback { Text(text(feedback)).font(.callout).fixedSize(horizontal: false, vertical: true) }
        }
        .fileImporter(isPresented: $choosingFile, allowedContentTypes: [.jpeg, .png], allowsMultipleSelection: false) { result in
            defer { fileTarget = nil }
            guard let source = fileTarget else { return }
            switch result {
            case let .success(urls):
                if let url = urls.first { operation = Operation(source: source, selection: nil, file: url) }
            case .failure: feedback = .journal(.imageUnreadable)
            }
        } onCancellation: {
            fileTarget = nil
        }
        .sheet(item: $operation) { request in
            BlogImageSheet(journal: journal, source: request.source, language: language, images: preferences.images,
                           selection: request.selection, file: request.file) {
                composer.invalidate()
                feedback = .saved
            }
        }
    }

    private func generate() {
        feedback = nil
        guard let selection = preferences.images.selection else { feedback = .setup; return }
        do {
            guard try preferences.images.hasKey() else { feedback = .setup; return }
            guard let targetID else { return }
            let source = try journal.imageAttachmentSource(id: targetID)
            operation = Operation(source: source, selection: selection, file: nil)
        } catch { report(error) }
    }

    private func upload() {
        feedback = nil
        guard let targetID else { return }
        do {
            fileTarget = try journal.imageAttachmentSource(id: targetID)
            choosingFile = true
        } catch { report(error) }
    }

    private func report(_ error: any Error) {
        if let error = error as? RemoteAIError { feedback = .remote(error) }
        else { feedback = .journal((error as? JournalError) ?? .openFailed) }
    }

    private func text(_ string: ImageGenerationString) -> String { string.text(language) }
}
