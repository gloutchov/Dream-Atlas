import Foundation

package struct InterpretationContent: Equatable, Sendable {
    private static let maximumTextBytes = 16_384
    private static let maximumTags = 8

    package let text: String
    package let tags: [String]

    package init?(text: String, tags: [String]) {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, cleaned.utf8.count <= Self.maximumTextBytes, !cleaned.contains("\0"),
              tags.count <= Self.maximumTags else { return nil }
        let normalized = tags.compactMap(DreamTag.normalized)
        guard !normalized.isEmpty, normalized.count == tags.count else { return nil }
        self.text = cleaned
        self.tags = Array(Set(normalized)).sorted()
    }
}

package struct DreamInterpretation: Identifiable, Equatable, Sendable {
    package let id: UUID
    package let dreamID: UUID
    package let createdAt: Date
    package let content: InterpretationContent
    package let isArchived: Bool

    package init(id: UUID = UUID(), dreamID: UUID, createdAt: Date = .now, content: InterpretationContent,
                 isArchived: Bool = false) {
        self.id = id
        self.dreamID = dreamID
        self.createdAt = createdAt
        self.content = content
        self.isArchived = isArchived
    }

    package func graphNode(title: String) -> DreamSummary {
        DreamSummary(id: id, title: title, date: createdAt, body: content.text, tags: Set(content.tags))
    }
}

@MainActor
package protocol DreamInterpretationStore: DreamStore {
    func interpretations() throws -> [DreamInterpretation]
    func saveInterpretation(_ content: InterpretationContent, for source: DreamEntry) throws -> DreamInterpretation
    func setArchived(_ archived: Bool, for interpretation: DreamInterpretation) throws -> DreamInterpretation
    func deleteInterpretation(_ interpretation: DreamInterpretation) throws
}
