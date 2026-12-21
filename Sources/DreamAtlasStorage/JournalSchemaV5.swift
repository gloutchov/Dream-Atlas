import DreamAtlasCore
import Foundation
import SwiftData

enum JournalSchemaV5: VersionedSchema {
    static let versionIdentifier = Schema.Version(5, 0, 0)
    static var models: [any PersistentModel.Type] { [Record.self, Attachment.self, Interpretation.self] }

    @Model
    final class Record {
        @Attribute(.unique) var id: UUID
        var title: String
        var day: Date
        var body: String
        var revision: Int
        var isArchived: Bool = false
        var tagEdits: Data?
        var richStory: Data?
        @Relationship(deleteRule: .cascade, inverse: \Attachment.record)
        var images: [Attachment]?

        init(dream: DreamDraft) {
            id = UUID()
            title = dream.title
            day = dream.date
            body = dream.body
            revision = 1
        }

        func summary() throws -> DreamSummary {
            DreamSummary(id: id, title: title, date: day, body: body, tagEdits: try decodedTagEdits(),
                         isArchived: isArchived)
        }

        func entry() throws -> DreamEntry {
            let attachments = (images ?? []).sorted { $0.position < $1.position }
            let images = attachments.map(\.image)
            let story = try richStory.map { try StoryDocument.decode($0, images: images, limits: .storageCeiling) }
            let dream = DreamDraft(title: title, date: day, body: body, tagEdits: try decodedTagEdits(),
                                   images: images, richStory: story)
            return DreamEntry(id: id, dream: dream, revision: revision, isArchived: isArchived)
        }

        func apply(_ dream: DreamDraft, context: ModelContext, limits: StoryLimits) throws {
            title = dream.title
            day = dream.date
            body = dream.body
            tagEdits = dream.tagEdits == DreamTagEdits() ? nil : try PropertyListEncoder().encode(dream.tagEdits)

            richStory = try dream.richStory?.encoded(limits: limits)

            var existing = Dictionary(grouping: images ?? [], by: \.id)
            images = dream.images.enumerated().map { position, image in
                if let matches = existing.removeValue(forKey: image.id), let attachment = matches.first {
                    for duplicate in matches.dropFirst() { context.delete(duplicate) }
                    attachment.caption = image.caption
                    attachment.position = position
                    return attachment
                }
                let attachment = Attachment(image: image, position: position)
                context.insert(attachment)
                return attachment
            }
            for removed in existing.values.joined() { context.delete(removed) }
        }

        private func decodedTagEdits() throws -> DreamTagEdits {
            guard let tagEdits else { return DreamTagEdits() }
            return try PropertyListDecoder().decode(DreamTagEdits.self, from: tagEdits)
        }
    }

    @Model
    final class Attachment {
        var id: UUID
        var data: Data
        var caption: String
        var position: Int
        var record: Record?

        init(image: DreamImage, position: Int) {
            id = image.id
            data = image.data
            caption = image.caption
            self.position = position
        }

        var image: DreamImage { DreamImage(id: id, data: data, caption: caption) }
    }

    @Model
    final class Interpretation {
        @Attribute(.unique) var id: UUID
        var dreamID: UUID
        var createdAt: Date
        var text: String
        var tags: Data
        var isArchived: Bool = false

        init(_ value: DreamInterpretation) throws {
            id = value.id
            dreamID = value.dreamID
            createdAt = value.createdAt
            text = value.content.text
            tags = try PropertyListEncoder().encode(value.content.tags)
            isArchived = value.isArchived
        }

        func value() throws -> DreamInterpretation {
            let raw = try PropertyListDecoder().decode([String].self, from: tags)
            guard let content = InterpretationContent(text: text, tags: raw) else { throw JournalError.openFailed }
            return DreamInterpretation(id: id, dreamID: dreamID, createdAt: createdAt, content: content, isArchived: isArchived)
        }
    }
}
