import AppKit
import DreamAtlasBlog
import DreamAtlasCore
import Observation

@MainActor @Observable
final class BlogComposer {
    private let journal: JournalSession
    private var selection: Set<UUID> = []
    private(set) var site: BlogSite?
    private(set) var previewID = UUID()
    private(set) var exportedFolder: URL?
    private(set) var issue: BlogString?
    private(set) var busy: BlogString?
    private var job: Task<Void, Never>?

    init(journal: JournalSession) { self.journal = journal }

    var hasSelection: Bool { !selection.isEmpty }

    func includes(_ dreamID: UUID) -> Bool { selection.contains(dreamID) }

    func select(_ included: Bool, dreamID: UUID) {
        guard includes(dreamID) != included else { return }
        if included { selection.insert(dreamID) }
        else { selection.remove(dreamID) }
        invalidate()
    }

    func invalidate() {
        site = nil
        exportedFolder = nil
        issue = nil
    }

    func generate(title: String, language: InterfaceLanguage) {
        guard busy == nil else { return }
        invalidate()
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, title.count <= BlogRenderer.titleLimit else {
            issue = .invalidTitle
            return
        }
        let limits = journal.limits.blog
        let posts: [BlogPost]
        do { posts = try savedPosts(limits: limits) }
        catch let error as BlogError { issue = BlogString(error: error, limits: limits); return }
        catch { issue = .loadFailed; return }

        busy = .generating
        perform(fallback: .loadFailed) {
            let site = try await Self.background {
                try BlogRenderer.render(title: title, posts: posts, language: language, limits: limits)
            }
            try Task.checkCancellation()
            self.site = site
            self.previewID = UUID()
        }
    }

    func export(language: InterfaceLanguage) {
        guard let site, busy == nil else { return }
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = BlogString.destination.text(in: language)
        panel.prompt = BlogString.choose.text(in: language)
        issue = nil
        busy = .exporting
        panel.begin { response in
            guard response == .OK, let parent = panel.url else {
                self.busy = nil
                return
            }
            self.perform(fallback: .exportFailed) {
                let folder = try await Self.background { try BlogExporter.write(site, inside: parent) }
                try Task.checkCancellation()
                self.exportedFolder = folder
            }
        }
    }

    func cancel() { job?.cancel() }

    private func savedPosts(limits: BlogLimits) throws -> [BlogPost] {
        guard !selection.isEmpty else { throw BlogError.noPosts }
        guard selection.count <= limits.postCount else { throw BlogError.tooManyPosts }
        var posts: [BlogPost] = []
        var bytes = 0
        for summary in journal.entries where includes(summary.id) {
            let entry = try journal.savedEntry(id: summary.id)
            let post = BlogPost(saved: entry)
            let imageBytes = post.imageBytes
            guard imageBytes <= limits.siteBytes - bytes else { throw BlogError.imageInputLimit }
            bytes += imageBytes
            posts.append(post)
        }
        guard posts.count == selection.count else { throw JournalError.entryChanged }
        return posts
    }

    private func perform(fallback: BlogString, _ operation: @escaping @MainActor () async throws -> Void) {
        job = Task {
            defer { busy = nil; job = nil }
            do { try await operation() }
            catch is CancellationError {}
            catch let error as BlogError { issue = BlogString(error: error, limits: journal.limits.blog) }
            catch { issue = fallback }
        }
    }

    private nonisolated static func background<T: Sendable>(_ operation: @escaping @Sendable () throws -> T) async throws -> T {
        let task = Task.detached(priority: .userInitiated, operation: operation)
        return try await withTaskCancellationHandler { try await task.value } onCancel: { task.cancel() }
    }
}
