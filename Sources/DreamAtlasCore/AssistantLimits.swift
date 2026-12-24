import Foundation

package struct AssistantLimits: Decodable, Equatable, Sendable {
    package let sources: Int
    package let excerptBytes: Int
    package let historyTurns: Int
    package let replyBytes: Int
    package let conversations: Int
    package let wikiNotes: Int
    package let wikiStateBytes: Int

    package static let defaults = Self(sources: 8, excerptBytes: 1_500, historyTurns: 8,
                                       replyBytes: 12_000, conversations: 16, wikiNotes: 2_000,
                                       wikiStateBytes: 32 * 1_024 * 1_024)

    private init(sources: Int, excerptBytes: Int, historyTurns: Int, replyBytes: Int, conversations: Int,
                 wikiNotes: Int, wikiStateBytes: Int) {
        self.sources = sources
        self.excerptBytes = excerptBytes
        self.historyTurns = historyTurns
        self.replyBytes = replyBytes
        self.conversations = conversations
        self.wikiNotes = wikiNotes
        self.wikiStateBytes = wikiStateBytes
    }

    package init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = Self.defaults
        let sources = try c.decodeIfPresent(Int.self, forKey: .sources) ?? defaults.sources
        let excerpt = try c.decodeIfPresent(Int.self, forKey: .excerptBytes) ?? defaults.excerptBytes
        let turns = try c.decodeIfPresent(Int.self, forKey: .historyTurns) ?? defaults.historyTurns
        let reply = try c.decodeIfPresent(Int.self, forKey: .replyBytes) ?? defaults.replyBytes
        let conversations = try c.decodeIfPresent(Int.self, forKey: .conversations) ?? defaults.conversations
        let notes = try c.decodeIfPresent(Int.self, forKey: .wikiNotes) ?? defaults.wikiNotes
        let state = try c.decodeIfPresent(Int.self, forKey: .wikiStateBytes) ?? defaults.wikiStateBytes
        guard (3...16).contains(sources), (256...4_096).contains(excerpt), (1...24).contains(turns),
              (512...24_000).contains(reply), (1...32).contains(conversations), (1...5_000).contains(notes),
              (128 * 1_024...64 * 1_024 * 1_024).contains(state) else {
            throw DecodingError.dataCorrupted(.init(codingPath: c.codingPath, debugDescription: "Invalid assistant limits"))
        }
        self.init(sources: sources, excerptBytes: excerpt, historyTurns: turns, replyBytes: reply,
                  conversations: conversations, wikiNotes: notes, wikiStateBytes: state)
    }

    private enum CodingKeys: String, CodingKey {
        case sources, excerptBytes, historyTurns, replyBytes, conversations, wikiNotes, wikiStateBytes
    }
}
