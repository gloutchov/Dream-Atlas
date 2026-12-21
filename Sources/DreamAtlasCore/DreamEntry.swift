import Foundation

public struct DreamEntry: Equatable, Identifiable, Sendable {
    public let id: UUID
    public let dream: DreamDraft
    public let revision: Int
    public let isArchived: Bool

    public init(id: UUID, dream: DreamDraft, revision: Int, isArchived: Bool = false) {
        self.id = id
        self.dream = dream
        self.revision = revision
        self.isArchived = isArchived
    }

    public var summary: DreamSummary {
        DreamSummary(id: id, title: dream.title, date: dream.date, body: dream.body, tagEdits: dream.tagEdits,
                     isArchived: isArchived)
    }
}

public struct DreamSummary: Identifiable, Sendable {
    public let id: UUID
    public let title: String
    public let date: Date
    public let tags: Set<String>
    public let isArchived: Bool
    private let body: String

    public init(id: UUID, title: String, date: Date, body: String, tagEdits: DreamTagEdits, isArchived: Bool = false) {
        self.init(id: id, title: title, date: date, body: body, tags: tagEdits.tags(in: body), isArchived: isArchived)
    }

    package init(id: UUID, title: String, date: Date, body: String, tags: Set<String>, isArchived: Bool = false) {
        self.id = id
        self.title = title
        self.date = date
        self.body = body
        self.tags = tags
        self.isArchived = isArchived
    }

    public func matches(_ query: String, locale: Locale) -> Bool {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return true }
        if term.hasPrefix("#"), let tag = DreamTag.normalized(term) { return tags.contains(tag) }
        func containsTerm(_ text: String) -> Bool {
            text.range(of: term, options: [.caseInsensitive, .diacriticInsensitive], locale: locale) != nil
        }
        return containsTerm(title) || containsTerm(body)
            || containsTerm(DreamDay.formatted(date, locale: locale)) || containsTerm(DreamDay.isoDate(date))
    }
}

public struct DreamDraft: Equatable, Sendable {
    public var title: String
    public var date: Date
    public var body: String
    public var tagEdits: DreamTagEdits
    public var images: [DreamImage]
    public var richStory: StoryDocument?

    public init(title: String = "", date: Date = DreamDay.today(), body: String = "",
                tagEdits: DreamTagEdits = DreamTagEdits(), images: [DreamImage] = [], richStory: StoryDocument? = nil) {
        self.title = title
        self.date = DreamDay.calendar.startOfDay(for: date)
        self.body = body
        self.tagEdits = tagEdits
        self.images = images
        self.richStory = richStory
    }

    public var story: StoryDocument { richStory ?? .legacy(body: body, images: images) }

    public func validated(limits: JournalLimits) throws -> Self {
        let normalizedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedTitle.isEmpty else { throw JournalError.emptyTitle }
        guard normalizedTitle.count <= limits.titleCharacters else { throw JournalError.titleTooLong }
        let plainText = richStory?.plainText ?? body
        guard plainText.utf8.count <= limits.bodyBytes else { throw JournalError.bodyTooLong }
        try tagEdits.validate(limit: limits.tagEditsPerDream)
        guard images.count <= limits.images.count else { throw JournalError.tooManyImages }
        guard Set(images.map(\.id)).count == images.count else { throw JournalError.invalidImage }
        for image in images { try image.validate(limits: limits.images) }
        try richStory?.validate(images: images, limits: limits.story)
        var normalized = self
        normalized.body = plainText
        normalized.title = normalizedTitle
        normalized.date = DreamDay.calendar.startOfDay(for: date)
        return normalized
    }
}

public enum DreamDay {
    public static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()

    public static func today(now: Date = .now, timeZone: TimeZone = .current) -> Date {
        let offset = timeZone.secondsFromGMT(for: now)
        return calendar.startOfDay(for: now.addingTimeInterval(TimeInterval(offset)))
    }

    public static func formatted(_ date: Date, locale: Locale) -> String {
        date.formatted(Date.FormatStyle(date: .numeric, time: .omitted, locale: locale, calendar: calendar, timeZone: .gmt))
    }

    public static func isoDate(_ date: Date) -> String {
        date.formatted(.iso8601.year().month().day().dateSeparator(.dash))
    }
}
