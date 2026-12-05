import Foundation

public struct StoryLimits: Decodable, Equatable, Sendable {
    public let documentBytes: Int
    public let noteBytes: Int
    public let noteCount: Int
    public let defaultFontSize: Int
    public let textInset: Int
    public let printMargin: Double
    public let paperWidth: Double
    public let paperHeight: Double

    public static let defaults = Self(documentBytes: 4 * 1024 * 1024, noteBytes: 16 * 1024,
                                      noteCount: 128, defaultFontSize: 15, textInset: 16)
    package static let storageCeiling = Self(documentBytes: 8 * 1024 * 1024, noteBytes: 32 * 1024,
                                             noteCount: 256, defaultFontSize: 15, textInset: 16)

    private init(documentBytes: Int, noteBytes: Int, noteCount: Int, defaultFontSize: Int, textInset: Int,
                 printMargin: Double = 48, paperWidth: Double = 595.28, paperHeight: Double = 841.89) {
        self.documentBytes = documentBytes
        self.noteBytes = noteBytes
        self.noteCount = noteCount
        self.defaultFontSize = defaultFontSize
        self.textInset = textInset
        self.printMargin = printMargin
        self.paperWidth = paperWidth
        self.paperHeight = paperHeight
    }

    private enum CodingKeys: String, CodingKey {
        case documentBytes, noteBytes, noteCount, defaultFontSize, textInset, printMargin, paperWidth, paperHeight
    }

    public init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        documentBytes = try fields.decode(Int.self, forKey: .documentBytes)
        noteBytes = try fields.decode(Int.self, forKey: .noteBytes)
        noteCount = try fields.decode(Int.self, forKey: .noteCount)
        defaultFontSize = try fields.decode(Int.self, forKey: .defaultFontSize)
        textInset = try fields.decode(Int.self, forKey: .textInset)
        printMargin = try fields.decodeIfPresent(Double.self, forKey: .printMargin) ?? Self.defaults.printMargin
        paperWidth = try fields.decodeIfPresent(Double.self, forKey: .paperWidth) ?? Self.defaults.paperWidth
        paperHeight = try fields.decodeIfPresent(Double.self, forKey: .paperHeight) ?? Self.defaults.paperHeight
        guard (1...Self.storageCeiling.documentBytes).contains(documentBytes),
              (1...Self.storageCeiling.noteBytes).contains(noteBytes), (1...Self.storageCeiling.noteCount).contains(noteCount),
              StoryStyle.fontSizes.contains(defaultFontSize), (4...48).contains(textInset),
              (36...80).contains(printMargin), (480...850).contains(paperWidth), (620...1200).contains(paperHeight) else {
            throw DecodingError.dataCorrupted(.init(codingPath: fields.codingPath, debugDescription: "Invalid editor configuration"))
        }
    }
}
