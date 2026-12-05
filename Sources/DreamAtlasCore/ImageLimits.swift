import Foundation

public struct ImageLimits: Decodable, Equatable, Sendable {
    public let count: Int
    public let bytes: Int
    public let pixels: Int
    public let longestEdge: Int
    public let captionCharacters: Int
    public let jpegQuality: Double

    public static let defaults = Self(count: 8, bytes: 8 * 1024 * 1024, pixels: 20_000_000, longestEdge: 2048,
                                      captionCharacters: 300, jpegQuality: 0.9)

    package init(count: Int, bytes: Int, pixels: Int, longestEdge: Int, captionCharacters: Int, jpegQuality: Double) {
        self.count = count
        self.bytes = bytes
        self.pixels = pixels
        self.longestEdge = longestEdge
        self.captionCharacters = captionCharacters
        self.jpegQuality = jpegQuality
    }

    private enum CodingKeys: String, CodingKey {
        case count, bytes, pixels, longestEdge, captionCharacters, jpegQuality
    }

    public init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        count = try fields.decode(Int.self, forKey: .count)
        bytes = try fields.decode(Int.self, forKey: .bytes)
        pixels = try fields.decode(Int.self, forKey: .pixels)
        longestEdge = try fields.decode(Int.self, forKey: .longestEdge)
        captionCharacters = try fields.decode(Int.self, forKey: .captionCharacters)
        jpegQuality = try fields.decode(Double.self, forKey: .jpegQuality)
        guard (1...12).contains(count), (1...10 * 1024 * 1024).contains(bytes),
              (1...32_000_000).contains(pixels), (1...3072).contains(longestEdge),
              (1...1024).contains(captionCharacters), (0.1...1).contains(jpegQuality) else {
            throw DecodingError.dataCorrupted(.init(codingPath: fields.codingPath, debugDescription: "Invalid image limits"))
        }
    }
}
