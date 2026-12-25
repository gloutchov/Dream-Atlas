import Foundation

package struct ReferencePhotoLimits: Decodable, Equatable, Sendable {
    package let count: Int
    package let bytes: Int
    package let nameCharacters: Int

    package static let defaults = Self(count: 24, bytes: 48 * 1024 * 1024, nameCharacters: 80)

    private init(count: Int, bytes: Int, nameCharacters: Int) {
        self.count = count
        self.bytes = bytes
        self.nameCharacters = nameCharacters
    }

    private enum CodingKeys: String, CodingKey { case count, bytes, nameCharacters }

    package init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        count = try fields.decode(Int.self, forKey: .count)
        bytes = try fields.decode(Int.self, forKey: .bytes)
        nameCharacters = try fields.decode(Int.self, forKey: .nameCharacters)
        guard (1...64).contains(count), (1...96 * 1024 * 1024).contains(bytes),
              (1...120).contains(nameCharacters) else {
            throw DecodingError.dataCorrupted(.init(codingPath: fields.codingPath,
                                                   debugDescription: "Invalid reference photo library limits"))
        }
    }
}
