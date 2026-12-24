import DreamAtlasCore
import Foundation

package enum WikiError: Error, Equatable { case invalidAnalysis, staleSources, unavailable, capacity }

package struct WikiTopic: Codable, Equatable, Sendable {
    package let name: String
    package let summary: String
}

package struct WikiAlias: Codable, Equatable, Sendable {
    package let tag: String
    package let synonym: String
}

package struct WikiRelation: Codable, Equatable, Sendable {
    package let from: JournalSourceID
    package let to: JournalSourceID
    package let reason: String
}

package struct WikiNote: Codable, Equatable, Identifiable, Sendable {
    package let id: UUID
    package let sources: [WikiReference]
    package let updatedAt: Date
    package let tags: [String]
    package let topics: [WikiTopic]
    package let aliases: [WikiAlias]
    package let links: [WikiRelation]

    package var title: String { sources.first?.title ?? "" }

    package var indexText: String {
        (topics.flatMap { [$0.name, $0.summary] } + links.map(\.reason)
         + aliases.flatMap { ["#" + $0.tag, "#" + $0.synonym] } + tags.map { "#" + $0 }).joined(separator: "\n")
    }

    var hasValidStructure: Bool {
        let ids = Set(sources.map(\.id))
        return sources.first?.id == JournalSourceID(.dream, id) && ids.count == sources.count
            && sources.count <= 16 && updatedAt.timeIntervalSinceReferenceDate.isFinite
            && sources.allSatisfy { Self.validText($0.title, bytes: 4_096) && $0.digest.utf8.count == 64 }
            && !topics.isEmpty && topics.count <= 6
            && topics.allSatisfy { Self.validText($0.name, bytes: 120) && Self.validText($0.summary, bytes: 800) }
            && tags.count <= 8 && tags.allSatisfy { DreamTag.normalized($0) == $0 }
            && aliases.count <= 8 && aliases.allSatisfy {
                DreamTag.normalized($0.tag) == $0.tag && DreamTag.normalized($0.synonym) == $0.synonym && $0.tag != $0.synonym
            }
            && links.count <= 12 && links.allSatisfy {
                $0.from != $0.to && ids.contains($0.from) && ids.contains($0.to) && Self.validText($0.reason, bytes: 480)
            }
    }

    static func validText(_ value: String, bytes: Int) -> Bool {
        !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && value.utf8.count <= bytes
            && !value.unicodeScalars.contains {
                CharacterSet.controlCharacters.contains($0) && $0 != "\n" && $0 != "\t"
            }
    }
}

package struct WikiAnalysis: Decodable, Sendable {
    struct Link: Decodable, Sendable {
        let from: String
        let to: String
        let reason: String
    }

    let tags: [String]
    let topics: [WikiTopic]
    let aliases: [WikiAlias]
    let links: [Link]

    package func validated(anchor: UUID, sources: [JournalSource], date: Date = .now) throws -> WikiNote {
        guard sources.first?.id == JournalSourceID(.dream, anchor),
              tags.count <= 8, topics.count <= 6, aliases.count <= 8, links.count <= 12 else {
            throw WikiError.invalidAnalysis
        }

        let cleanedTags = tags.compactMap(DreamTag.normalized)
        let vocabulary = sources.reduce(into: Set(cleanedTags)) { $0.formUnion($1.tags) }
        var seenAliases: Set<[String]> = []
        let cleanedAliases = aliases.compactMap { alias -> WikiAlias? in
            guard let tag = DreamTag.normalized(alias.tag), let synonym = DreamTag.normalized(alias.synonym),
                  tag != synonym, vocabulary.contains(tag), vocabulary.contains(synonym),
                  seenAliases.insert([tag, synonym].sorted()).inserted else { return nil }
            return WikiAlias(tag: tag, synonym: synonym)
        }
        let labels = Dictionary(uniqueKeysWithValues: sources.enumerated().map { ("S\($0.offset + 1)", $0.element.id) })
        var seenLinks: Set<[String]> = []
        let cleanedLinks = links.compactMap { link -> WikiRelation? in
            guard let from = labels[link.from], let to = labels[link.to], from != to,
                  WikiNote.validText(link.reason, bytes: 480),
                  seenLinks.insert([from.key, to.key].sorted()).inserted else { return nil }
            return WikiRelation(from: from, to: to, reason: link.reason)
        }
        let note = WikiNote(id: anchor, sources: sources.map(\.reference), updatedAt: date,
                            tags: Array(Set(cleanedTags)).sorted(), topics: topics,
                            aliases: cleanedAliases, links: cleanedLinks)
        guard note.hasValidStructure else { throw WikiError.invalidAnalysis }
        return note
    }
}
