import Foundation

public struct DreamEntry: Equatable, Identifiable, Sendable {
    public let id: UUID
    public let dream: DreamDraft
    public let revision: Int

    public init(id: UUID, dream: DreamDraft, revision: Int) {
        self.id = id
        self.dream = dream
        self.revision = revision
    }

    public func matches(_ query: String, locale: Locale) -> Bool {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return true }
        func containsTerm(_ text: String) -> Bool {
            text.range(of: term, options: [.caseInsensitive, .diacriticInsensitive], locale: locale) != nil
        }
        return containsTerm(dream.title) || containsTerm(dream.body)
            || containsTerm(DreamDay.formatted(dream.date, locale: locale)) || containsTerm(DreamDay.isoDate(dream.date))
    }
}

public struct DreamDraft: Equatable, Sendable {
    public var title: String
    public var date: Date
    public var body: String

    public init(title: String = "", date: Date = DreamDay.today(), body: String = "") {
        self.title = title
        self.date = DreamDay.calendar.startOfDay(for: date)
        self.body = body
    }

    public func validated(limits: JournalLimits) throws -> Self {
        let normalizedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedTitle.isEmpty else { throw JournalError.emptyTitle }
        guard normalizedTitle.count <= limits.titleCharacters else { throw JournalError.titleTooLong }
        guard body.utf8.count <= limits.bodyBytes else { throw JournalError.bodyTooLong }
        return Self(title: normalizedTitle, date: date, body: body)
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
