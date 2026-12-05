import Foundation

public struct BlogLimits: Decodable, Equatable, Sendable {
    public let postCount: Int
    public let siteBytes: Int

    public static let defaults = Self(postCount: 50, siteBytes: 96 * 1024 * 1024)

    private init(postCount: Int, siteBytes: Int) {
        self.postCount = postCount
        self.siteBytes = siteBytes
    }

    private enum CodingKeys: String, CodingKey { case postCount, siteBytes }

    public init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        let posts = try fields.decode(Int.self, forKey: .postCount)
        let bytes = try fields.decode(Int.self, forKey: .siteBytes)
        guard (1...150).contains(posts), (1...(256 * 1024 * 1024)).contains(bytes) else {
            throw DecodingError.dataCorrupted(.init(codingPath: fields.codingPath, debugDescription: "Invalid blog limits"))
        }
        self.init(postCount: posts, siteBytes: bytes)
    }
}
