import DreamAtlasCore
import Foundation
import SwiftData

enum JournalSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] { [Record.self] }

    @Model
    final class Record {
        @Attribute(.unique) var id: UUID
        var title: String
        var day: Date
        var body: String
        var revision: Int

        init(dream: DreamDraft) {
            id = UUID()
            title = dream.title
            day = dream.date
            body = dream.body
            revision = 1
        }

        func update(from dream: DreamDraft) {
            title = dream.title
            day = dream.date
            body = dream.body
            revision += 1
        }

        var entry: DreamEntry {
            DreamEntry(id: id, dream: DreamDraft(title: title, date: day, body: body), revision: revision)
        }
    }
}
