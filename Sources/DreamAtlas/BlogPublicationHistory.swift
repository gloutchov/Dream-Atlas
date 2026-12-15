import Darwin
import DreamAtlasBlog
import DreamAtlasCore
import DreamAtlasPages
import Foundation
import Observation

@MainActor @Observable
final class BlogPublicationHistory {
    struct Record: Codable, Equatable {
        let year: Int
        let title: String
        let publishedAt: Date?
    }

    struct Pending: Codable, Equatable, Identifiable {
        struct Post: Codable, Equatable {
            let id: UUID
            let title: String
        }

        let id: String
        let submittedAt: Date
        let posts: [Post]
    }

    private struct Repository: Codable {
        var records: [UUID: Record] = [:]
        var pending: [Pending] = []
    }

    private enum Failure: Error { case unreadable, invalidRecord }
    private static let maximumFileBytes = 8 * 1024 * 1024

    static let maximumTitleCharacters = 512
    static var currentYear: Int { year(of: .now) }

    private let file: URL
    private var repositories: [Int64: Repository] = [:]
    private(set) var available = true

    init(file: URL) {
        self.file = file
        do {
            if let data = try Self.read(file) {
                let decoded = try JSONDecoder().decode([Int64: Repository].self, from: data)
                guard decoded.allSatisfy({ id, repository in
                    id > 0 && repository.records.values.allSatisfy {
                        (1...9999).contains($0.year) && Self.validTitle($0.title)
                    } && repository.pending.allSatisfy {
                        Self.validCommit($0.id) && !$0.posts.isEmpty && $0.posts.allSatisfy { Self.validTitle($0.title) }
                    }
                }) else { throw Failure.invalidRecord }
                repositories = decoded
            }
        } catch { available = false }
    }

    func records(for destination: PagesDestination?) -> [UUID: Record] {
        destination.flatMap { repositories[$0.repositoryID]?.records } ?? [:]
    }

    func pending(for destination: PagesDestination?) -> [Pending] {
        destination.flatMap { repositories[$0.repositoryID]?.pending } ?? []
    }

    func recordLegacy(_ post: BlogPublicationPost, year: Int, for destination: PagesDestination) throws {
        guard (1...Self.currentYear).contains(year), Self.validTitle(post.title) else { throw Failure.invalidRecord }
        var repository = repositories[destination.repositoryID] ?? Repository()
        repository.records[post.id] = Record(year: year, title: post.title, publishedAt: nil)
        try save(repository, for: destination)
    }

    func stage(_ posts: [BlogPublicationPost], commit: String, for destination: PagesDestination,
               submittedAt: Date = .now) throws {
        var repository = repositories[destination.repositoryID] ?? Repository()
        guard !posts.isEmpty, !repository.pending.contains(where: { $0.id == commit }) else { return }
        guard Self.validCommit(commit), posts.allSatisfy({ Self.validTitle($0.title) }) else {
            throw Failure.invalidRecord
        }
        repository.pending.append(Pending(id: commit, submittedAt: submittedAt,
                                          posts: posts.map { Pending.Post(id: $0.id, title: $0.title) }))
        try save(repository, for: destination)
    }

    func resolve(commit: String, build: PagesPublicationBuild, for destination: PagesDestination) throws {
        guard var repository = repositories[destination.repositoryID],
              let index = repository.pending.firstIndex(where: { $0.id == commit }),
              build.status != .waiting else { return }
        let edition = repository.pending.remove(at: index)
        if build.status == .published {
            let publishedAt = build.completedAt ?? edition.submittedAt
            let year = Self.year(of: publishedAt)
            for post in edition.posts {
                let previous = repository.records[post.id]
                let firstYear = min(year, previous?.year ?? year)
                if let previous, let latest = previous.publishedAt, latest > publishedAt {
                    repository.records[post.id] = Record(year: firstYear, title: previous.title, publishedAt: latest)
                } else {
                    repository.records[post.id] = Record(year: firstYear, title: post.title, publishedAt: publishedAt)
                }
            }
        }
        try save(repository, for: destination)
    }

    private func save(_ repository: Repository, for destination: PagesDestination) throws {
        guard available else { throw Failure.unreadable }
        var updated = repositories
        updated[destination.repositoryID] = repository
        let data = try JSONEncoder().encode(updated)
        guard data.count <= Self.maximumFileBytes else { throw Failure.unreadable }
        try data.write(to: file, options: .atomic)
        repositories = updated
    }

    private static func read(_ file: URL) throws -> Data? {
        let descriptor = file.withUnsafeFileSystemRepresentation {
            $0.map { Darwin.open($0, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK) } ?? -1
        }
        if descriptor < 0 && errno == ENOENT { return nil }
        guard descriptor >= 0 else { throw Failure.unreadable }
        let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        defer { try? handle.close() }
        var attributes = stat()
        guard fstat(descriptor, &attributes) == 0, (attributes.st_mode & S_IFMT) == S_IFREG,
              attributes.st_uid == geteuid(), attributes.st_nlink == 1,
              attributes.st_size <= maximumFileBytes else { throw Failure.unreadable }
        let data = try handle.read(upToCount: maximumFileBytes + 1) ?? Data()
        guard data.count <= maximumFileBytes else { throw Failure.unreadable }
        return data
    }

    private static func validTitle(_ title: String) -> Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && title.count <= maximumTitleCharacters
    }

    private static func validCommit(_ commit: String) -> Bool {
        commit.utf8.count == 40 && commit.allSatisfy { "0123456789abcdef".contains($0) }
    }

    private static func year(of date: Date) -> Int {
        DreamDay.calendar.component(.year, from: date)
    }
}
