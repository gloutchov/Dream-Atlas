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

    public init(entries: [DreamSummary]) {
        var dreams: [UUID: DreamSummary] = [:]
        var index: [String: [DreamSummary]] = [:]
        for dream in entries where dreams[dream.id] == nil {
            dreams[dream.id] = dream
            for tag in dream.tags {
                index[tag, default: []].append(dream)
            }
        }
        dreamsByID = dreams
        dreamsByTag = index
    }

    public func neighborhood(of id: UUID, preferredTag: String? = nil) -> Neighborhood? {
        guard let dream = dreamsByID[id] else { return nil }
        let tags: [SharedTag] = dream.tags.sorted().compactMap { tag in
            guard let matches = dreamsByTag[tag], matches.count > 1 else { return nil }
            return SharedTag(name: tag, dreamCount: matches.count - 1)
        }
        let active = tags.first { $0.name == preferredTag } ?? tags.first
        let related = active.flatMap { dreamsByTag[$0.name] }?.filter { $0.id != id } ?? []
        return Neighborhood(dream: dream, sharedTags: tags, activeTag: active, relatedDreams: related)
    }
}
