import Foundation

public enum StoryAlignment: String, CaseIterable, Codable, Sendable {
    case left, center, right, justified
}

public enum StoryImagePlacement: String, CaseIterable, Codable, Sendable {
    case block, left, right
}

public enum StoryBaseline: String, Codable, Sendable {
    case normal, superscript, subscriptText
}

public struct StoryStyle: Codable, Equatable, Sendable {
    public static let fontSizes = 8...72

    public var bold = false
    public var italic = false
    public var underline = false
    public var quote = false
    public var alignment: StoryAlignment = .left
    public var baseline: StoryBaseline = .normal
    public var fontSize: Int?
    public var link: String?

    public init() {}
}

public struct StoryNote: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public var text: String

    public init(id: UUID = UUID(), text: String) {
        self.id = id
        self.text = text
    }
}

public enum StoryRun: Codable, Equatable, Sendable {
    case text(String, StoryStyle)
    case image(UUID)
    case note(StoryNote)
}

public struct StoryDocument: Codable, Equatable, Sendable {
    private(set) public var version = 1
    public let runs: [StoryRun]
    private let imagePlacements: [UUID: StoryImagePlacement]?

    public init(runs: [StoryRun], imagePlacements: [UUID: StoryImagePlacement] = [:]) {
        self.runs = runs
        let positioned = imagePlacements.filter { $0.value != .block }
        self.imagePlacements = positioned.isEmpty ? nil : positioned
    }

    public func placement(of imageID: UUID) -> StoryImagePlacement {
        imagePlacements?[imageID] ?? .block
    }

    package func replacingRuns(_ runs: [StoryRun]) -> Self {
        Self(runs: runs, imagePlacements: imagePlacements ?? [:])
    }

    public static func legacy(body: String, images: [DreamImage]) -> Self {
        var runs: [StoryRun] = body.isEmpty ? [] : [.text(body, StoryStyle())]
        for image in images {
            if !runs.isEmpty { runs.append(.text("\n", StoryStyle())) }
            runs.append(.image(image.id))
        }
        return Self(runs: runs)
    }

    public var plainText: String {
        runs.compactMap { run in
            if case let .text(text, _) = run { return text }
            return nil
        }.joined()
    }

    public var notes: [StoryNote] {
        runs.compactMap { run in
            if case let .note(note) = run { return note }
            return nil
        }
    }

    public func validate(images: [DreamImage], limits: StoryLimits) throws {
        guard version == 1 else { throw JournalError.invalidStory }
        var imageIDs: Set<UUID> = []
        var noteIDs: Set<UUID> = []
        for run in runs {
            switch run {
            case let .text(_, style):
                if let size = style.fontSize, !StoryStyle.fontSizes.contains(size) { throw JournalError.invalidStory }
                if let link = style.link, StoryWebLink.url(link) == nil { throw JournalError.invalidLink }
            case let .image(id):
                guard imageIDs.insert(id).inserted else { throw JournalError.invalidStory }
            case let .note(note):
                guard noteIDs.insert(note.id).inserted else { throw JournalError.invalidStory }
                guard !note.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                      note.text.utf8.count <= limits.noteBytes else { throw JournalError.invalidNote }
            }
        }
        guard imageIDs == Set(images.map(\.id)),
              imagePlacements?.keys.allSatisfy(imageIDs.contains) != false else { throw JournalError.invalidStory }
        guard noteIDs.count <= limits.noteCount else { throw JournalError.tooManyNotes }
    }

    public func encoded(limits: StoryLimits) throws -> Data {
        let data = try PropertyListEncoder().encode(self)
        guard data.count <= limits.documentBytes else { throw JournalError.storyTooLarge }
        return data
    }

    public static func decode(_ data: Data, images: [DreamImage], limits: StoryLimits) throws -> Self {
        guard data.count <= limits.documentBytes else { throw JournalError.storyTooLarge }
        let story = try PropertyListDecoder().decode(Self.self, from: data)
        try story.validate(images: images, limits: limits)
        return story
    }
}

public enum StoryWebLink {
    public static func url(_ input: String) -> URL? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.utf8.count <= 4096,
              text.rangeOfCharacter(from: .whitespacesAndNewlines.union(.controlCharacters)) == nil,
              let components = URLComponents(string: text),
              let scheme = components.scheme?.lowercased(), scheme == "https" || scheme == "http",
              let host = components.host, !host.isEmpty,
              components.user == nil, components.password == nil else { return nil }
        return components.url
    }
}
