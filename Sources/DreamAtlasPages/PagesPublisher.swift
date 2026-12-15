import CryptoKit
import DreamAtlasBlog
import DreamAtlasCore
import Foundation

package enum PagesProgress: Equatable, Sendable {
    case checking
    case uploading(done: Int, total: Int, uploadedBytes: Int)
    case committing(uploadedBytes: Int)
}

package struct PagesReceipt: Equatable, Sendable {
    package let url: URL
    package let commit: String
    package let uploadedBytes: Int

    package var editionURL: URL {
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        components?.queryItems = [URLQueryItem(name: "edition", value: commit)]
        return components?.url ?? url
    }
}

package enum PagesBuildStatus: Equatable, Sendable {
    case waiting, published, failed
}

package struct PagesPublicationBuild: Equatable, Sendable {
    package let status: PagesBuildStatus
    package let completedAt: Date?

    package init(status: PagesBuildStatus, completedAt: Date? = nil) {
        self.status = status
        self.completedAt = completedAt
    }
}

package struct PagesPublisher: Sendable {
    private let api: PagesAPI
    private let destination: PagesDestination
    private let limits: PagesEditionLimits
    private let staged = StagedBlobs()

    package init(destination: PagesDestination, token: String, timeout: Int) {
        self.init(destination: destination, token: token, timeout: timeout, send: PagesAPI.network(timeout: timeout))
    }

    init(destination: PagesDestination, token: String, timeout: Int = AppConfiguration.defaults.pagesRequestTimeoutSeconds,
         limits: PagesEditionLimits = .github,
         send: @escaping PagesAPI.Sender) {
        self.destination = destination
        self.limits = limits
        api = PagesAPI(destination: destination, token: token, timeout: timeout, send: send)
    }

    package func publish(_ site: BlogSite, progress: @Sendable (PagesProgress) async -> Void) async throws -> PagesReceipt {
        if let limit = limits.exceeded(by: site) { throw PagesError.editionTooLarge(limit) }
        guard site.files[BlogSite.homePath]?.format == .html,
              site.files.allSatisfy({ path, file in
                  Self.validFilePath(path) && path.hasSuffix(".\(file.format.rawValue)")
              }) else { throw PagesError.invalidResponse }

        await progress(.checking)
        let (pagesURL, author, customDomain) = try await validateDestination()
        let head = try await headSHA()
        let previous: Commit = try await api.get("/git/commits/\(head)")
        let root = try await tree(previous.tree.sha)
        let oldSite = try await readSite(in: root, customDomain: customDomain)
        let edition = try await makeSiteEntries(site, oldSite: oldSite, progress: progress)

        await progress(.committing(uploadedBytes: edition.blobBytes))
        let published: Object = try await api.write("/git/trees", body: TreeUpdate(tree: edition.entries))
        let siteSHA = try Self.checkedSHA(published.sha)
        let uploadedBytes = edition.blobBytes + edition.inlineBytes
        await progress(.committing(uploadedBytes: uploadedBytes))
        if oldSite.sha == siteSHA {
            guard try await headSHA() == head else { throw PagesError.conflict }
            return PagesReceipt(url: pagesURL, commit: head, uploadedBytes: uploadedBytes)
        }

        let docs = TreeEntry(path: "docs", mode: "040000", type: "tree", sha: siteSHA)
        let newRoot: Object = try await api.write("/git/trees", body: TreeUpdate(base_tree: root.sha, tree: [docs]))
        let rootSHA = try Self.checkedSHA(newRoot.sha)
        let candidate: Object = try await api.write("/git/commits", body: CommitUpdate(
            tree: rootSHA, parents: [head], author: author, committer: author
        ))
        let commit = try Self.checkedSHA(candidate.sha)
        guard try await headSHA() == head else { throw PagesError.conflict }
        try await publishRef(commit)
        return PagesReceipt(url: pagesURL, commit: commit, uploadedBytes: uploadedBytes)
    }

    package func buildStatus(for receipt: PagesReceipt) async throws -> PagesBuildStatus {
        try await publicationBuild(commit: receipt.commit).status
    }

    package func publicationBuild(commit: String, searchRecent: Bool = false) async throws -> PagesPublicationBuild {
        _ = try Self.checkedSHA(commit)
        let latest: Build
        do {
            latest = try await api.get("/pages/builds/latest", missing: .setup)
        } catch PagesError.setup {
            return PagesPublicationBuild(status: .waiting)
        }
        if latest.commit == commit { return latest.publicationBuild }
        if searchRecent {
            let recent: [Build] = try await api.get("/pages/builds", missing: .setup)
            if let match = recent.first(where: { $0.commit == commit }) { return match.publicationBuild }
        }
        return PagesPublicationBuild(status: .waiting)
    }

    package func recentPublicationBuilds() async throws -> [String: PagesPublicationBuild] {
        _ = try await validateDestination()
        let recent: [Build] = try await api.get("/pages/builds", missing: .setup)
        var builds: [String: PagesPublicationBuild] = [:]
        for build in recent {
            let commit = try Self.checkedSHA(build.commit)
            let current = builds[commit]
            let candidate = build.publicationBuild
            if current == nil || (current?.status != .published && candidate.status == .published) {
                builds[commit] = candidate
            }
        }
        return builds
    }

    private func validateDestination() async throws -> (URL, Identity, String?) {
        let repo: Repository = try await api.get("")
        guard repo.id == destination.repositoryID, repo.default_branch == "main",
              repo.full_name.caseInsensitiveCompare(destination.name) == .orderedSame,
              repo.owner.id > 0, repo.owner.login.caseInsensitiveCompare(destination.owner) == .orderedSame,
              !repo.fork, !repo.archived else { throw PagesError.destination }
        let info: Pages = try await api.get("/pages", missing: .setup)
        guard info.build_type == "legacy",
              info.source?.branch == "main", info.source?.path == "/docs",
              info.publicSite,
              let url = URL(string: info.html_url),
              let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              parts.scheme == "https", let host = parts.host?.lowercased(),
              parts.user == nil, parts.password == nil, parts.port == nil,
              parts.query == nil, parts.fragment == nil else { throw PagesError.setup }
        let customDomain = info.cname?.lowercased()
        if let customDomain {
            guard Self.validDomain(customDomain), host == customDomain,
                  parts.percentEncodedPath.isEmpty || parts.percentEncodedPath == "/" else { throw PagesError.setup }
        } else {
            guard host == "\(destination.owner.lowercased()).github.io",
                  parts.percentEncodedPath.caseInsensitiveCompare("/\(destination.repository)/") == .orderedSame else {
                throw PagesError.setup
            }
        }
        let author = Identity(name: repo.owner.login, email: "\(repo.owner.id)+\(repo.owner.login)@users.noreply.github.com")
        return (url, author, customDomain)
    }

    private static func validDomain(_ value: String) -> Bool {
        guard value.utf8.count <= 253 else { return false }
        let labels = value.split(separator: ".", omittingEmptySubsequences: false)
        return labels.count >= 2 && labels.last?.contains(where: \.isLetter) == true && labels.allSatisfy { label in
            (1...63).contains(label.utf8.count) && label.first != "-" && label.last != "-"
                && label.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }
        }
    }

    private func headSHA() async throws -> String {
        let ref: Ref = try await api.get("/git/ref/heads/main", missing: .setup)
        return try Self.checkedSHA(ref.object.sha)
    }

    private func publishRef(_ sha: String) async throws {
        do {
            let ref: Ref = try await api.write("/git/refs/heads/main", method: "PATCH", body: RefUpdate(sha: sha))
            guard ref.object.sha == sha else { throw PagesError.invalidResponse }
        } catch let error as PagesError where error == .network || error == .invalidResponse {
            // A lost response can follow a successful update. Never resend a write automatically.
            guard (try? await headSHA()) == sha else { throw error }
        }
    }

    private func tree(_ rawSHA: String, recursive: Bool = false) async throws -> GitTree {
        let sha = try Self.checkedSHA(rawSHA)
        let tree: GitTree = try await api.get("/git/trees/\(sha)", recursive: recursive)
        guard tree.sha == sha, !tree.truncated else { throw PagesError.invalidResponse }
        return tree
    }

    private func readSite(in root: GitTree, customDomain: String?) async throws -> (sha: String?, blobs: [String: String]) {
        guard let docs = root.tree.first(where: { $0.path == "docs" }) else {
            guard customDomain == nil else { throw PagesError.customDomain }
            return (nil, [:])
        }
        guard docs.type == "tree", docs.mode == "040000", let sha = docs.sha else {
            throw PagesError.protectedFolder
        }
        let old = try await tree(sha, recursive: true)
        var blobs: [String: String] = [:]
        for entry in old.tree {
            if entry.type == "tree", entry.mode == "040000", Self.directories.contains(entry.path) { continue }
            let isDomainFile = entry.path == "CNAME" && customDomain != nil
                && entry.size.map { (1...255).contains($0) } == true
            guard entry.type == "blob", entry.mode == "100644",
                  entry.path == ".nojekyll" || isDomainFile || Self.validFilePath(entry.path),
                  blobs[entry.path] == nil, let sha = entry.sha else { throw PagesError.protectedFolder }
            blobs[entry.path] = try Self.checkedSHA(sha)
        }
        guard blobs[".nojekyll"] == Self.blobSHA(Data()) else { throw PagesError.protectedFolder }
        if let customDomain {
            guard let cnameSHA = blobs["CNAME"] else { throw PagesError.customDomain }
            try await verifyDomainFile(sha: cnameSHA, domain: customDomain)
        }
        return (sha, blobs)
    }

    private func verifyDomainFile(sha: String, domain: String) async throws {
        let file: DomainBlob = try await api.get("/git/blobs/\(sha)", missing: .customDomain)
        guard file.sha == sha, file.encoding == "base64", (1...255).contains(file.size), file.content.utf8.count <= 512,
              let bytes = Data(base64Encoded: file.content.components(separatedBy: .newlines).joined()),
              bytes.count == file.size, Self.blobSHA(bytes) == sha,
              let text = String(data: bytes, encoding: .utf8),
              text.trimmingCharacters(in: .newlines).lowercased() == domain else { throw PagesError.customDomain }
    }

    private func makeSiteEntries(_ site: BlogSite, oldSite: (sha: String?, blobs: [String: String]),
                                 progress: @Sendable (PagesProgress) async -> Void) async throws -> PreparedTree {
        let paths = site.files.keys.sorted()
        var entries = [TreeEntry(path: ".nojekyll", content: "")]
        if let cname = oldSite.blobs["CNAME"] {
            entries.append(TreeEntry(path: "CNAME", sha: cname))
        }
        var remoteBlobs = await staged.identifiers.union(oldSite.blobs.values)
        // Keep tree requests small even when a collection contains many long stories.
        let inlineBudget = 256 * 1024
        var inlineBytes = 0
        var blobBytes = 0
        for (index, path) in paths.enumerated() {
            try Task.checkCancellation()
            guard let file = site.files[path] else { throw PagesError.invalidResponse }
            guard let data = try? file.read() else { throw PagesError.editionUnavailable }
            let sha = Self.blobSHA(data)
            if remoteBlobs.contains(sha) {
                entries.append(TreeEntry(path: path, sha: sha))
            } else if (file.format == .html || file.format == .css), data.count <= inlineBudget - inlineBytes {
                guard let text = String(data: data, encoding: .utf8) else { throw PagesError.invalidResponse }
                entries.append(TreeEntry(path: path, content: text))
                inlineBytes += data.count
            } else {
                let blob: Object = try await api.write("/git/blobs", body: BlobUpdate(content: data.base64EncodedString()))
                guard blob.sha == sha else { throw PagesError.invalidResponse }
                blobBytes += data.count
                remoteBlobs.insert(sha)
                await staged.record(sha)
                entries.append(TreeEntry(path: path, sha: sha))
            }
            await progress(.uploading(done: index + 1, total: paths.count, uploadedBytes: blobBytes))
        }
        return PreparedTree(entries: entries, blobBytes: blobBytes, inlineBytes: inlineBytes)
    }

    private static let directories: Set<String> = ["assets", "posts", "styles"]

    private static func validFilePath(_ path: String) -> Bool {
        if path == BlogSite.homePath || path == BlogSite.archivePath || path == "styles/site.css" { return true }
        let parts = path.split(separator: "/", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return false }
        if parts[0] == "styles", parts[1].hasPrefix("site-"), parts[1].hasSuffix(".css") {
            let hash = parts[1].dropFirst(5).dropLast(4)
            return hash.count == 16 && hash.allSatisfy { "0123456789abcdef".contains($0) }
        }
        guard ["assets", "posts"].contains(parts[0]) else { return false }
        let leaf = parts[1].split(separator: ".", omittingEmptySubsequences: false)
        guard leaf.count == 2, let slug = leaf.first, !slug.isEmpty, slug.utf8.count <= 100,
              slug.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }) else { return false }
        return parts[0] == "posts" ? leaf[1] == "html" : ["jpg", "png", "webp"].contains(leaf[1])
    }

    private static func checkedSHA(_ value: String) throws -> String {
        guard value.utf8.count == 40, value.allSatisfy({ "0123456789abcdef".contains($0) }) else {
            throw PagesError.invalidResponse
        }
        return value
    }

    static func blobSHA(_ data: Data) -> String {
        // GitHub Git objects are addressed by their Git blob identifier.
        var hash = Insecure.SHA1()
        hash.update(data: Data("blob \(data.count)\0".utf8))
        hash.update(data: data)
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }
}

private struct PreparedTree {
    let entries: [TreeEntry]
    let blobBytes: Int
    let inlineBytes: Int
}

package enum PagesSizeLimit: Equatable, Sendable { case site, file, tree }

package struct PagesEditionLimits: Sendable {
    let siteBytes: Int
    let fileBytes: Int
    let treeBytes: Int

    // Reserve room in the recursive Git tree response for the repository URL,
    // directories, .nojekyll and any existing CNAME as well as entry metadata.
    package static let github = Self(siteBytes: 1_000_000_000, fileBytes: 100 * 1024 * 1024, treeBytes: 7_000_000)

    package func exceeded(by site: BlogSite) -> PagesSizeLimit? {
        guard site.byteCount <= siteBytes else { return .site }
        guard site.files.values.allSatisfy({ $0.byteCount <= fileBytes }) else { return .file }
        let estimatedTree = site.files.keys.reduce(4_096) { $0 + $1.utf8.count + 384 }
        return estimatedTree > treeBytes ? .tree : nil
    }
}

private actor StagedBlobs {
    private(set) var identifiers: Set<String> = []

    func record(_ sha: String) { identifiers.insert(sha) }
}

private struct Repository: Decodable {
    struct Owner: Decodable { let id: Int64; let login: String }
    let id: Int64
    let full_name: String
    let default_branch: String
    let owner: Owner
    let fork: Bool
    let archived: Bool
}

private struct Pages: Decodable {
    struct Source: Decodable { let branch: String; let path: String }
    let html_url: String
    let cname: String?
    let build_type: String?
    let source: Source?
    let publicSite: Bool

    enum CodingKeys: String, CodingKey {
        case html_url, cname, build_type, source
        case publicSite = "public"
    }
}

private struct DomainBlob: Decodable {
    let sha: String
    let size: Int
    let encoding: String
    let content: String
}

private struct Object: Decodable { let sha: String }
private struct Commit: Decodable { let tree: Object }
private struct Ref: Decodable { let object: Object }
private struct Build: Decodable {
    let commit: String
    let status: String
    let updated_at: String?

    var publicationBuild: PagesPublicationBuild {
        switch status {
        case "built":
            let completedAt = updated_at.flatMap { try? Date.ISO8601FormatStyle().parse($0) }
            return PagesPublicationBuild(status: .published, completedAt: completedAt)
        case "errored", "failed": return PagesPublicationBuild(status: .failed)
        default: return PagesPublicationBuild(status: .waiting)
        }
    }
}

private struct GitTree: Decodable {
    let sha: String
    let truncated: Bool
    let tree: [TreeEntry]
}

private struct TreeEntry: Codable {
    let path: String
    var mode = "100644"
    var type = "blob"
    var sha: String?
    var content: String?
    var size: Int?
}

private struct TreeUpdate: Encodable {
    var base_tree: String?
    let tree: [TreeEntry]
}

private struct BlobUpdate: Encodable {
    let content: String
    let encoding = "base64"
}

private struct CommitUpdate: Encodable {
    let message = "Publish Dream Atlas blog edition"
    let tree: String
    let parents: [String]
    let author: Identity
    let committer: Identity
}

private struct Identity: Encodable {
    let name: String
    let email: String
}

private struct RefUpdate: Encodable {
    let sha: String
    let force = false
}
