@testable import DreamAtlas
import DreamAtlasBlog
import DreamAtlasCore
import DreamAtlasPages
import Foundation
import Testing

@MainActor @Test func tracksOnlyConfirmedPublicationsAndKeepsFirstYearPerDestination() throws {
    let parent = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: parent) }
    let file = parent.appendingPathComponent("blog-publications.json")
    let history = BlogPublicationHistory(file: file)
    let primary = try destination(id: 1)
    let alternate = try destination(id: 2)
    let id = UUID()
    let edition = [BlogPublicationPost(id: id, title: "First public title")]
    let first = String(repeating: "a", count: 40)
    let second = String(repeating: "b", count: 40)
    let failed = String(repeating: "c", count: 40)
    try history.stage(edition, commit: first, for: primary)
    try history.resolve(commit: first, build: PagesPublicationBuild(status: .waiting), for: primary)
    #expect(history.records(for: primary).isEmpty)
    #expect(BlogPublicationHistory(file: file).pending(for: primary).map(\.id) == [first])

    try history.stage([BlogPublicationPost(id: id, title: "Later public title")], commit: second, for: primary)
    let laterDate = try date(year: 2026)
    try history.resolve(commit: second, build: PagesPublicationBuild(status: .published, completedAt: laterDate), for: primary)
    let firstDate = try date(year: 2025)
    try history.resolve(commit: first, build: PagesPublicationBuild(status: .published, completedAt: firstDate), for: primary)
    #expect(history.records(for: primary)[id]?.year == 2025)
    #expect(history.records(for: primary)[id]?.title == "Later public title")
    #expect(history.records(for: alternate).isEmpty)

    try history.stage([BlogPublicationPost(id: id, title: "Failed edition")], commit: failed, for: primary)
    try history.resolve(commit: failed, build: PagesPublicationBuild(status: .failed), for: primary)
    #expect(history.pending(for: primary).isEmpty)
    #expect(BlogPublicationHistory(file: file).records(for: primary)[id]?.title == "Later public title")
}

@MainActor @Test func recordsLegacyAttestationLocallyAndRejectsUnreadableHistory() throws {
    let parent = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: parent) }
    let file = parent.appendingPathComponent("history.json")
    let history = BlogPublicationHistory(file: file)
    let target = try destination(id: 7)
    let post = BlogPublicationPost(id: UUID(), title: "Existing public title")
    try history.recordLegacy(post, year: 2022, for: target)
    #expect(BlogPublicationHistory(file: file).records(for: target)[post.id]?.year == 2022)
    #expect(throws: (any Error).self) {
        try history.recordLegacy(post, year: BlogPublicationHistory.currentYear + 1, for: target)
    }

    let link = parent.appendingPathComponent("linked-history.json")
    try FileManager.default.createSymbolicLink(at: link, withDestinationURL: file)
    let blocked = BlogPublicationHistory(file: link)
    #expect(!blocked.available)
    #expect(throws: (any Error).self) { try blocked.recordLegacy(post, year: 2023, for: target) }
    #expect(BlogPublicationHistory(file: file).records(for: target)[post.id]?.year == 2022)
}

private func destination(id: Int64) throws -> PagesDestination {
    let repository = try #require(PagesRepository(owner: "synthetic-owner", repository: "synthetic-blog"))
    return try #require(PagesDestination(repository: repository, repositoryID: id))
}

private func date(year: Int) throws -> Date {
    try #require(DreamDay.calendar.date(from: DateComponents(year: year, month: 1, day: 1)))
}
