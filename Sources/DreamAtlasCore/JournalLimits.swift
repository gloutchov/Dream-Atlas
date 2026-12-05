import Foundation

public struct JournalLimits: Decodable, Equatable, Sendable {
    public let titleCharacters: Int
    public let bodyBytes: Int
    public let images: ImageLimits
    public let story: StoryLimits
    public let blog: BlogLimits
    public let tagEditsPerDream: Int

    public static let defaults = Self(titleCharacters: 160, bodyBytes: 256 * 1024,
                                      images: .defaults, story: .defaults, blog: .defaults, tagEditsPerDream: 128)

    private init(titleCharacters: Int, bodyBytes: Int, images: ImageLimits, story: StoryLimits,
                 blog: BlogLimits, tagEditsPerDream: Int) {
        self.titleCharacters = titleCharacters
        self.bodyBytes = bodyBytes
        self.images = images
        self.story = story
        self.blog = blog
        self.tagEditsPerDream = tagEditsPerDream
    }

    private enum CodingKeys: String, CodingKey {
        case titleCharacters, bodyBytes, images, story, blog, tagEditsPerDream
    }

    public init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        let title = try fields.decode(Int.self, forKey: .titleCharacters)
        let body = try fields.decode(Int.self, forKey: .bodyBytes)
        let tagEdits = try fields.decodeIfPresent(Int.self, forKey: .tagEditsPerDream) ?? Self.defaults.tagEditsPerDream
        guard (1...512).contains(title) else {
            throw DecodingError.dataCorruptedError(forKey: .titleCharacters, in: fields, debugDescription: "Invalid title limit")
        }
        guard (1...1_048_576).contains(body) else {
            throw DecodingError.dataCorruptedError(forKey: .bodyBytes, in: fields, debugDescription: "Invalid body limit")
        }
        guard (1...256).contains(tagEdits) else {
            throw DecodingError.dataCorruptedError(forKey: .tagEditsPerDream, in: fields, debugDescription: "Invalid tag limit")
        }
        self.init(titleCharacters: title, bodyBytes: body,
                  images: try fields.decodeIfPresent(ImageLimits.self, forKey: .images) ?? .defaults,
                  story: try fields.decodeIfPresent(StoryLimits.self, forKey: .story) ?? .defaults,
                  blog: try fields.decodeIfPresent(BlogLimits.self, forKey: .blog) ?? .defaults,
                  tagEditsPerDream: tagEdits)
    }
}
