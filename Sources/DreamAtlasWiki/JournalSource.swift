import CryptoKit
import DreamAtlasCore
import Foundation

package struct JournalSourceID: Codable, Equatable, Hashable, Sendable {
    package enum Kind: String, Codable, Hashable, Sendable { case dream, interpretation }
    package let kind: Kind
    package let uuid: UUID

    package init(_ kind: Kind, _ uuid: UUID) {
        self.kind = kind
        self.uuid = uuid
    }

    package var key: String { "\(kind.rawValue)-\(uuid.uuidString.lowercased())" }
}

package struct JournalSource: Identifiable, Sendable {
    package let id: JournalSourceID
    package let dreamID: UUID
    package let title: String
    package let text: String
    package let tags: Set<String>
    package let archived: Bool
    package let date: Date

    package init(id: JournalSourceID, dreamID: UUID, title: String, text: String, tags: Set<String>,
                 archived: Bool, date: Date = .now) {
        self.id = id
        self.dreamID = dreamID
        self.title = title
        self.text = text
        self.tags = tags
        self.archived = archived
        self.date = date
    }

    package var reference: WikiReference {
        var hash = SHA256()
        for value in [id.key, dreamID.uuidString, title, text, String(date.timeIntervalSinceReferenceDate)] {
            hash.update(data: Data("\(value.utf8.count):".utf8))
            hash.update(data: Data(value.utf8))
        }
        let digest = hash.finalize().map { String(format: "%02x", $0) }.joined()
        let scalars = title.unicodeScalars.filter { !CharacterSet.controlCharacters.contains($0) }
        let name = String(String.UnicodeScalarView(scalars)).trimmingCharacters(in: .whitespacesAndNewlines)
        let displayTitle = name.isEmpty ? id.key : JournalRetrieval.clipped(name, maxBytes: 512)
        return WikiReference(id: id, title: displayTitle, digest: digest)
    }
}

package struct WikiReference: Codable, Equatable, Hashable, Sendable {
    package let id: JournalSourceID
    package let title: String
    package let digest: String
}

package enum ConversationScope: Hashable, Sendable {
    case journal
    case dream(UUID)
}

package struct JournalCorpus: Sendable {
    package let sources: [JournalSource]
    private let byID: [JournalSourceID: JournalSource]

    package init(_ journal: [DreamSummary], interpretations: [DreamInterpretation]) {
        let dreams = journal.map {
            JournalSource(id: JournalSourceID(.dream, $0.id), dreamID: $0.id, title: $0.title,
                          text: $0.body, tags: $0.tags, archived: $0.isArchived, date: $0.date)
        }
        let titles = Dictionary(uniqueKeysWithValues: journal.map { ($0.id, $0.title) })
        let readings = interpretations.compactMap { item -> JournalSource? in
            guard let title = titles[item.dreamID] else { return nil }
            return JournalSource(id: JournalSourceID(.interpretation, item.id), dreamID: item.dreamID,
                                 title: title, text: item.content.text, tags: Set(item.content.tags),
                                 archived: item.isArchived, date: item.createdAt)
        }
        sources = dreams + readings
        byID = Dictionary(uniqueKeysWithValues: sources.map { ($0.id, $0) })
    }

    package subscript(_ id: JournalSourceID) -> JournalSource? { byID[id] }

    package func containsCurrent(_ reference: WikiReference) -> Bool {
        self[reference.id]?.reference == reference
    }
}
