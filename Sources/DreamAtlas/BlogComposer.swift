import AppKit
import DreamAtlasBlog
import DreamAtlasCore
import ImageIO
import Observation

struct BlogImageChoice: Identifiable {
    let id: UUID
    let caption: String
    let thumbnail: CGImage?

    init(_ image: DreamImage) {
        id = image.id
        caption = image.caption
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 96
        ]
        thumbnail = CGImageSourceCreateWithData(image.data as CFData, nil).flatMap {
            CGImageSourceCreateThumbnailAtIndex($0, 0, options as CFDictionary)
        }
    }
}

@MainActor @Observable
final class BlogComposer {
    private let journal: JournalSession
    private var selection: [UUID: Set<UUID>] = [:]
    private(set) var imageChoices: [UUID: [BlogImageChoice]] = [:]
    private(set) var site: BlogSite?
    private(set) var previewID = UUID()
    private(set) var exportedFolder: URL?
    private(set) var issue: BlogString?
    private(set) var busy: BlogString?
    private var job: Task<Void, Never>?

    var title = "Dream Atlas" {
        didSet { if title != oldValue { invalidate() } }
    }

    init(journal: JournalSession) { self.journal = journal }

    var hasSelection: Bool { !selection.isEmpty }

    func includes(_ dreamID: UUID) -> Bool { selection[dreamID] != nil }

    func includes(_ imageID: UUID, in dreamID: UUID) -> Bool {
        selection[dreamID]?.contains(imageID) ?? false
    }

    func select(_ included: Bool, dreamID: UUID) {
        invalidate()
        guard included else {
            selection.removeValue(forKey: dreamID)
            imageChoices.removeValue(forKey: dreamID)
            return
        }
        guard selection.count < journal.limits.blog.postCount else {
            issue = .tooManyPosts
            return
        }
        do {
            let entry = try journal.savedEntry(id: dreamID)
            let images = Dictionary(uniqueKeysWithValues: entry.dream.images.map { ($0.id, $0) })
            imageChoices[dreamID] = entry.dream.story.runs.compactMap { run in
                guard case let .image(id) = run, let image = images[id] else { return nil }
                return BlogImageChoice(image)
            }
            selection[dreamID] = []
        } catch { issue = .loadFailed }
    }

    func select(_ included: Bool, imageID: UUID, dreamID: UUID) {
        invalidate()
        if included { selection[dreamID]?.insert(imageID) }
        else { selection[dreamID]?.remove(imageID) }
    }

    func invalidate() {
        site = nil
        exportedFolder = nil
        issue = nil
    }

    func generate(language: InterfaceLanguage) {
        guard busy == nil else { return }
        invalidate()
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, title.count <= BlogRenderer.titleLimit else {
            issue = .invalidTitle
            return
        }
        let limits = journal.limits.blog
        let posts: [BlogPost]
        do { posts = try savedPosts(byteLimit: limits.siteBytes) }
        catch let error as BlogError { issue = BlogString(error: error); return }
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

    private func savedPosts(byteLimit: Int) throws -> [BlogPost] {
        var posts: [BlogPost] = []
        var bytes = 0
        for summary in journal.entries {
            guard let imageIDs = selection[summary.id] else { continue }
            let entry = try journal.savedEntry(id: summary.id)
            guard imageIDs.isSubset(of: Set(entry.dream.images.map(\.id))) else { throw JournalError.entryChanged }
            let post = BlogPost(saved: entry, including: imageIDs)
            bytes += post.imageBytes
            guard bytes <= byteLimit else { throw BlogError.sizeLimit }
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
            catch let error as BlogError { issue = BlogString(error: error) }
            catch { issue = fallback }
        }
    }

    private nonisolated static func background<T: Sendable>(_ operation: @escaping @Sendable () throws -> T) async throws -> T {
        let task = Task.detached(priority: .userInitiated, operation: operation)
        return try await withTaskCancellationHandler { try await task.value } onCancel: { task.cancel() }
    }
}
