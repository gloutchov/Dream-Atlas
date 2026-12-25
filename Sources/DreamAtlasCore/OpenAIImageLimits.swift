import Foundation

package struct OpenAIImageLimits: Decodable, Equatable, Sendable {
    package let referenceCount: Int
    package let referenceBytes: Int
    package let promptBytes: Int
    package let commentBytes: Int
    package let responseBytes: Int
    package let timeoutSeconds: Int
    package let size: String
    package let quality: String

    package static let defaults = Self(referenceCount: 4, referenceBytes: 8 * 1024 * 1024,
                                       promptBytes: 24_000, commentBytes: 1_024, responseBytes: 16 * 1024 * 1024,
                                       timeoutSeconds: 180, size: "1536x1024", quality: "medium")

    private init(referenceCount: Int, referenceBytes: Int, promptBytes: Int, commentBytes: Int,
                 responseBytes: Int, timeoutSeconds: Int, size: String, quality: String) {
        self.referenceCount = referenceCount
        self.referenceBytes = referenceBytes
        self.promptBytes = promptBytes
        self.commentBytes = commentBytes
        self.responseBytes = responseBytes
        self.timeoutSeconds = timeoutSeconds
        self.size = size
        self.quality = quality
    }

    private enum CodingKeys: String, CodingKey {
        case referenceCount, referenceBytes, promptBytes, commentBytes, responseBytes, timeoutSeconds, size, quality
    }

    package init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        referenceCount = try fields.decode(Int.self, forKey: .referenceCount)
        referenceBytes = try fields.decode(Int.self, forKey: .referenceBytes)
        promptBytes = try fields.decode(Int.self, forKey: .promptBytes)
        commentBytes = try fields.decode(Int.self, forKey: .commentBytes)
        responseBytes = try fields.decode(Int.self, forKey: .responseBytes)
        timeoutSeconds = try fields.decode(Int.self, forKey: .timeoutSeconds)
        size = try fields.decode(String.self, forKey: .size)
        quality = try fields.decode(String.self, forKey: .quality)
        guard (1...16).contains(referenceCount), (1...12 * 1024 * 1024).contains(referenceBytes),
              (1...32_000).contains(promptBytes), (1...promptBytes).contains(commentBytes),
              (1...24 * 1024 * 1024).contains(responseBytes), (10...300).contains(timeoutSeconds),
              ["1024x1024", "1536x1024", "1024x1536"].contains(size), ["low", "medium", "high"].contains(quality)
        else {
            throw DecodingError.dataCorrupted(.init(codingPath: fields.codingPath, debugDescription: "Invalid OpenAI image limits"))
        }
    }
}
