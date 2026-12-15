import DreamAtlasCore
import Foundation
import SwiftData

enum JournalSchemaV4: VersionedSchema {
    static let versionIdentifier = Schema.Version(4, 0, 0)
    static var models: [any PersistentModel.Type] {
        [JournalSchemaV3.Record.self, JournalSchemaV3.Attachment.self, Interpretation.self]
    }

    @Model
    final class Interpretation {
        @Attribute(.unique) var id: UUID
        var dreamID: UUID
        var createdAt: Date
        var text: String
        var tags: Data

        init(_ value: DreamInterpretation) throws {
            id = value.id
            dreamID = value.dreamID
            createdAt = value.createdAt
            text = value.content.text
            tags = try PropertyListEncoder().encode(value.content.tags)
        }

        func value() throws -> DreamInterpretation {
            let raw = try PropertyListDecoder().decode([String].self, from: tags)
            guard let content = InterpretationContent(text: text, tags: raw) else { throw JournalError.openFailed }
            return DreamInterpretation(id: id, dreamID: dreamID, createdAt: createdAt, content: content)
        }
    }
}
