import Foundation

public struct CorrelationGraph: Sendable {
    public struct SharedTag: Identifiable, Equatable, Sendable {
        public let name: String
        public let dreamCount: Int

        public var id: String { name }
    }

    public struct Neighborhood: Sendable {
        public let dream: DreamSummary
        public let sharedTags: [SharedTag]
        public let activeTag: SharedTag?
        public let relatedDreams: [DreamSummary]

        public func matchingDreams(_ query: String, locale: Locale) -> [DreamSummary] {
            relatedDreams.filter { $0.matches(query, locale: locale) }
        }
    }

    private let dreamsByID: [UUID: DreamSummary]
    private let dreamsByTag: [String: [DreamSummary]]
    private let dreams: [DreamSummary]
    package let sharedTags: [SharedTag]

    public init(entries: [DreamSummary]) {
        var dreams: [UUID: DreamSummary] = [:]
        var orderedDreams: [DreamSummary] = []
        var index: [String: [DreamSummary]] = [:]
        for dream in entries where dreams[dream.id] == nil {
            dreams[dream.id] = dream
            orderedDreams.append(dream)
            for tag in dream.tags {
                index[tag, default: []].append(dream)
            }
        }
        dreamsByID = dreams
        dreamsByTag = index
        self.dreams = orderedDreams
        sharedTags = index.compactMap { tag, matches in
            matches.count > 1 ? SharedTag(name: tag, dreamCount: matches.count) : nil
        }.sorted { $0.name < $1.name }
    }

    package func dreams(withTag tag: String?) -> [DreamSummary] {
        guard let tag else { return dreams }
        return dreamsByTag[tag] ?? []
    }

    package func relatedDreams(of id: UUID, tags: [SharedTag]) -> [DreamSummary] {
        var seen: Set<UUID> = [id]
        return tags.flatMap { tag in
            (dreamsByTag[tag.name] ?? []).filter { seen.insert($0.id).inserted }
        }
    }

    private func sharedTags(for dream: DreamSummary) -> [SharedTag] {
        return dream.tags.sorted().compactMap { tag in
            guard let matches = dreamsByTag[tag], matches.count > 1 else { return nil }
            return SharedTag(name: tag, dreamCount: matches.count - 1)
        }
    }

    public func neighborhood(of id: UUID, preferredTag: String? = nil) -> Neighborhood? {
        guard let dream = dreamsByID[id] else { return nil }
        let tags = sharedTags(for: dream)
        let active = tags.first { $0.name == preferredTag } ?? tags.first
        let related = active.flatMap { dreamsByTag[$0.name] }?.filter { $0.id != id } ?? []
        return Neighborhood(dream: dream, sharedTags: tags, activeTag: active, relatedDreams: related)
    }
}
