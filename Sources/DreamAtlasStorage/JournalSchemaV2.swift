import DreamAtlasCore
import Foundation
import SwiftData

enum JournalSchemaV2: VersionedSchema {
    static let versionIdentifier = Schema.Version(2, 0, 0)
    static var models: [any PersistentModel.Type] { [Record.self, Attachment.self] }

    @Model
    final class Record {
        @Attribute(.unique) var id: UUID
        var title: String
        var day: Date
        var body: String
        var revision: Int
        var tagEdits: Data?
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
            DreamSummary(id: id, title: title, date: day, body: body, tagEdits: try decodedTagEdits())
        }

        func entry() throws -> DreamEntry {
            let attachments = (images ?? []).sorted { $0.position < $1.position }
            let dream = DreamDraft(title: title, date: day, body: body,
                                   tagEdits: try decodedTagEdits(), images: attachments.map(\.image))
            return DreamEntry(id: id, dream: dream, revision: revision)
        }

        func apply(_ dream: DreamDraft, context: ModelContext) throws {
            title = dream.title
            day = dream.date
            body = dream.body
            tagEdits = dream.tagEdits == DreamTagEdits() ? nil : try PropertyListEncoder().encode(dream.tagEdits)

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
}

enum JournalMigration: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [JournalSchemaV1.self, JournalSchemaV2.self] }

    static var stages: [MigrationStage] {
        [.lightweight(fromVersion: JournalSchemaV1.self, toVersion: JournalSchemaV2.self)]
    }
}
