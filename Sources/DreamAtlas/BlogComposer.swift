import AppKit
import DreamAtlasBlog
import DreamAtlasCore
import DreamAtlasPages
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
    var canCancel: Bool { job != nil }

    func includes(_ dreamID: UUID) -> Bool { selection.contains(dreamID) }

    func select(_ included: Bool, dreamID: UUID) {
        guard includes(dreamID) != included else { return }
        if included { selection.insert(dreamID) }
        else { selection.remove(dreamID) }
        invalidate()
    }

    func archiveEntries(records: [UUID: BlogPublicationHistory.Record], before year: Int) -> [BlogArchiveEntry] {
        let savedIDs = Set(journal.dreams(archived: false).map(\.id))
        return records.compactMap { id, record in
            guard savedIDs.contains(id), !selection.contains(id), record.year < year else { return nil }
            return BlogArchiveEntry(year: record.year, title: record.title)
        }
        .sorted { ($0.year, $0.title) > ($1.year, $1.title) }
    }

    func reportHistoryIssue() { issue = .historyFailed }

    func invalidate() {
        site = nil
        exportedFolder = nil
        issue = nil
    }

    func generate(title: String, language: InterfaceLanguage, siteURL: String = "", archive: [BlogArchiveEntry] = []) {
        guard busy == nil else { return }
        invalidate()
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, title.count <= BlogRenderer.titleLimit else {
            issue = .invalidTitle
            return
        }
        guard !selection.isEmpty else { issue = .noPosts; return }
        let ordered = journal.dreams(archived: false).compactMap { includes($0.id) ? $0.id : nil }
        guard ordered.count == selection.count else { issue = .loadFailed; return }
        let journal = self.journal
        let limits = journal.limits.blog

        busy = .generating(0, ordered.count)
        perform(fallback: .loadFailed) {
            let site = try await Self.background {
                var renderer = try BlogRenderer(title: title, language: language, limits: limits, siteURL: siteURL)
                for (index, id) in ordered.enumerated() {
                    try Task.checkCancellation()
                    let entry = try await journal.savedEntry(id: id)
                    guard !entry.isArchived else { throw JournalError.openFailed }
                    try renderer.append(BlogPost(saved: entry))
                    await self.reportProgress(index + 1, total: ordered.count)
                }
                return try renderer.finish(archive: archive)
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

    func reportPagesLimit(_ limit: PagesSizeLimit) { issue = .pagesLimit(limit) }

    private func reportProgress(_ done: Int, total: Int) { busy = .generating(done, total) }

    private func perform(fallback: BlogString, _ operation: @escaping @MainActor () async throws -> Void) {
        job = Task {
            defer { busy = nil; job = nil }
            do { try await operation() }
            catch is CancellationError {}
            catch let error as BlogError { issue = BlogString(error: error) }
            catch { issue = fallback }
        }
    }

    private nonisolated static func background<T: Sendable>(_ operation: @escaping @Sendable () async throws -> T) async throws -> T {
        let task = Task.detached(priority: .userInitiated, operation: operation)
        return try await withTaskCancellationHandler { try await task.value } onCancel: { task.cancel() }
    }
}
