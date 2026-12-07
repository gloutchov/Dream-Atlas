import Foundation

public enum DreamTag {
    private static let name = #"[\p{L}\p{N}_][\p{L}\p{M}\p{N}_]*"#
    private static let validName = try! NSRegularExpression(pattern: "\\A" + name + "\\z")
    private static let hashtag = try! NSRegularExpression(pattern: #"(?<![\p{L}\p{M}\p{N}_#/@])#("# + name + ")")
    private static let locale = Locale(identifier: "en_US_POSIX")

    public static func normalized(_ input: String) -> String? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = trimmed.hasPrefix("#") ? String(trimmed.dropFirst()) : trimmed
        let canonical = name.folding(options: [.caseInsensitive], locale: locale).precomposedStringWithCanonicalMapping
        guard canonical.unicodeScalars.count <= 48,
              validName.firstMatch(in: canonical, range: NSRange(canonical.startIndex..., in: canonical)) != nil else {
            return nil
        }
        return canonical
    }

    public static func detected(in body: String) -> Set<String> {
        var tags: Set<String> = []
        forEachHashtag(in: body) { name, _ in tags.insert(name) }
        return tags
    }

    package static func hashtagMarkerOffsets(in body: String) -> [Int] {
        var offsets: [Int] = []
        forEachHashtag(in: body) { _, offset in offsets.append(offset) }
        return offsets
    }

    private static func forEachHashtag(in body: String, visit: @escaping (String, Int) -> Void) {
        let bounds = NSRange(body.startIndex..., in: body)
        hashtag.enumerateMatches(in: body, range: bounds) { match, _, _ in
            guard let match, let range = Range(match.range(at: 1), in: body),
                  let tag = normalized(String(body[range])) else { return }
            visit(tag, match.range.location)
        }
    }
}

public struct DreamTagEdits: Codable, Equatable, Sendable {
    private var added: Set<String> = []
    private var hidden: Set<String> = []

    public init() {}

    public func tags(in body: String) -> Set<String> {
        DreamTag.detected(in: body).subtracting(hidden).union(added)
    }

    public mutating func add(_ input: String, in body: String, limit: Int) throws {
        guard let tag = DreamTag.normalized(input) else { throw JournalError.invalidTag }
        var edits = self
        edits.hidden.remove(tag)
        if !DreamTag.detected(in: body).contains(tag) { edits.added.insert(tag) }
        try edits.validate(limit: limit)
        self = edits
    }

    public mutating func remove(_ tag: String, in body: String, limit: Int) throws {
        var edits = self
        edits.added.remove(tag)
        if DreamTag.detected(in: body).contains(tag) { edits.hidden.insert(tag) }
        try edits.validate(limit: limit)
        self = edits
    }

    func validate(limit: Int) throws {
        guard added.count + hidden.count <= limit else { throw JournalError.tooManyTagEdits }
    }
}
