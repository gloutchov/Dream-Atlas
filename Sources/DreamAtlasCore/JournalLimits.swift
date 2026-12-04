import Foundation

public struct JournalLimits: Decodable, Equatable, Sendable {
    public let titleCharacters: Int
    public let bodyBytes: Int

    public static let defaults = Self(titleCharacters: 160, bodyBytes: 256 * 1024)

    private init(titleCharacters: Int, bodyBytes: Int) {
        self.titleCharacters = titleCharacters
        self.bodyBytes = bodyBytes
    }

    private enum CodingKeys: String, CodingKey {
        case titleCharacters, bodyBytes
    }

    public init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        let title = try fields.decode(Int.self, forKey: .titleCharacters)
        let body = try fields.decode(Int.self, forKey: .bodyBytes)
        guard (1...512).contains(title) else {
            throw DecodingError.dataCorruptedError(forKey: .titleCharacters, in: fields, debugDescription: "Invalid title limit")
        }
        guard (1...1_048_576).contains(body) else {
            throw DecodingError.dataCorruptedError(forKey: .bodyBytes, in: fields, debugDescription: "Invalid body limit")
        }
        self.init(titleCharacters: title, bodyBytes: body)
    }
}
