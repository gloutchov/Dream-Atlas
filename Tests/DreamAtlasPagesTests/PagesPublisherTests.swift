import DreamAtlasBlog
import DreamAtlasCore
@testable import DreamAtlasPages
import Foundation
import Testing

private let repositoryName = "owner-for-tests/Synthetic-Blog"
private let fixtureToken = "github_pat_fixture-placeholder"
private let initial = String(repeating: "1", count: 40)
private let root = String(repeating: "2", count: 40)
private let oldEdition = String(repeating: "3", count: 40)
private let newEdition = String(repeating: "4", count: 40)
private let newRoot = String(repeating: "5", count: 40)
private let revision = String(repeating: "6", count: 40)

@Test func publishesAnAtomicReplacementOfDocsWithOnlyTheGeneratedEdition() async throws {
    let mock = MockGitHub()
    let publisher = try makePublisher(mock)
    let bytes = try #require(Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+a5xsAAAAASUVORK5CYII="))
    let edition = try site(images: [DreamImage(data: bytes, caption: "Visible synthetic caption")])
    let progress = CapturedProgress()
    let receipt = try await publisher.publish(edition) { await progress.record($0) }
    #expect(receipt.commit == revision)
    #expect(receipt.url.absoluteString == "https://owner-for-tests.github.io/Synthetic-Blog/")
    #expect(receipt.editionURL.absoluteString == "https://owner-for-tests.github.io/Synthetic-Blog/?edition=\(revision)")
    let snapshot = await mock.snapshot()
    #expect(snapshot.refUpdated)
    #expect(snapshot.rootUpdateIsScoped)
    #expect(snapshot.refIsNonForcing)
    #expect(snapshot.includesOnlyGitHubRequests)
    #expect(snapshot.paths == Set(edition.files.keys).union([".nojekyll"]))
    #expect(!snapshot.paths.contains("posts/obsolete.html"))
    let iconPath = try #require(edition.files.keys.first { $0.hasPrefix("assets/dream-atlas-logo-") })
    #expect(snapshot.paths.contains(iconPath))
    #expect(snapshot.article.contains("<link rel=\"icon\" type=\"image/png\" href=\"../\(iconPath)\">"))
    #expect(snapshot.hasExactText)
    #expect(snapshot.article.contains("<figcaption>Visible synthetic caption</figcaption>"))
    #expect(snapshot.paths.contains { $0.hasPrefix("assets/synthetic-dream-1.") })
    let images = try edition.files.values.filter { $0.format == .png || $0.format == .webp }.map { try $0.read() }
    #expect(snapshot.uploadedBytes.count == images.count)
    #expect(Set(snapshot.uploadedBytes) == Set(images))
    let binaryBytes = images.reduce(0) { $0 + $1.count }
    let phases = await progress.values
    #expect(phases.contains(.uploading(done: edition.files.count, total: edition.files.count, uploadedBytes: binaryBytes)))
    #expect(Array(phases.suffix(2)) == [.committing(uploadedBytes: binaryBytes), .committing(uploadedBytes: edition.byteCount)])
    #expect(receipt.uploadedBytes == edition.byteCount)
}

@Test func publishesArchivePageThroughTheSameAtomicEdition() async throws {
    let mock = MockGitHub()
    let edition = try site(archive: [BlogArchiveEntry(year: 2020, title: "Former public title")])
    let publisher = try makePublisher(mock)
    _ = try await publisher.publish(edition) { _ in }
    let snapshot = await mock.snapshot()
    #expect(snapshot.refUpdated && snapshot.refIsNonForcing)
    #expect(snapshot.paths == Set(edition.files.keys).union([".nojekyll"]))
    #expect(snapshot.paths.contains(BlogSite.archivePath))
    #expect(!snapshot.paths.contains("posts/obsolete.html"))
}

@Test func findsConfirmedEarlierBuildAndReadsItsTimestamp() async throws {
    let mock = MockGitHub()
    await mock.setBuild(commit: revision, status: "building")
    let publisher = try makePublisher(mock)
    let archived = try await publisher.publicationBuild(commit: oldEdition, searchRecent: true)
    #expect(archived.status == .published)
    #expect(archived.completedAt.map(DreamDay.isoDate) == "2025-12-31")
    #expect(try await publisher.recentPublicationBuilds()[oldEdition] == archived)
    #expect(try await publisher.publicationBuild(commit: revision).status == .waiting)
}

@Test func publishesAtTheCustomDomainAndPreservesTheExistingCNAMEBlob() async throws {
    let mock = MockGitHub(.customDomain)
    let edition = try site()
    let receipt = try await makePublisher(mock).publish(edition) { _ in }
    #expect(receipt.url.absoluteString == "https://dreams.example.test/")
    #expect(receipt.editionURL.absoluteString == "https://dreams.example.test/?edition=\(revision)")
    let snapshot = await mock.snapshot()
    #expect(snapshot.paths == Set(edition.files.keys).union([".nojekyll", "CNAME"]))
    #expect(snapshot.preservedDomainBlob)
    #expect(snapshot.refUpdated && snapshot.includesOnlyGitHubRequests)
    let images = try edition.files.values.filter { $0.format == .png || $0.format == .webp }.map { try $0.read() }
    #expect(snapshot.uploadedBytes == images)
}

@Test func blocksOversizedEditionsBeforeContactingGitHub() async throws {
    let edition = try site()
    let limits: [(PagesEditionLimits, PagesSizeLimit)] = [
        (PagesEditionLimits(siteBytes: edition.byteCount - 1, fileBytes: .max, treeBytes: .max), .site),
        (PagesEditionLimits(siteBytes: .max, fileBytes: 1, treeBytes: .max), .file),
        (PagesEditionLimits(siteBytes: .max, fileBytes: .max, treeBytes: 4096), .tree),
    ]
    for (limit, reason) in limits {
        let mock = MockGitHub()
        let publisher = try makePublisher(mock, limits: limit)
        await #expect(throws: PagesError.editionTooLarge(reason)) { try await publisher.publish(edition) { _ in } }
        #expect(await mock.snapshot().requestCount == 0)
    }
    #expect(PagesEditionLimits.github.exceeded(by: edition) == nil)
}

@Test func rejectsUnverifiedCustomDomainsBeforeWriting() async throws {
    for (mode, expected) in [(MockGitHub.Mode.mismatchedDomainURL, PagesError.setup),
                             (.missingCNAME, .customDomain), (.mismatchedCNAME, .customDomain),
                             (.linkedCNAME, .protectedFolder), (.unconfiguredCNAME, .protectedFolder)] {
        let mock = MockGitHub(mode)
        let publisher = try makePublisher(mock)
        let edition = try site()
        await #expect(throws: expected) { try await publisher.publish(edition) { _ in } }
        #expect(await mock.snapshot().writeCount == 0)
    }
}

@Test func rejectsWrongRepositoryPagesSourceAndOtherFilesBeforeWriting() async throws {
    for mode in [MockGitHub.Mode.wrongID, .wrongSource, .wrongHost, .unknownFile, .symlink, .missingMarker] {
        let mock = MockGitHub(mode)
        let publisher = try makePublisher(mock)
        let edition = try site()
        let expected: PagesError
        switch mode {
        case .wrongID: expected = .destination
        case .wrongSource, .wrongHost: expected = .setup
        default: expected = .protectedFolder
        }
        await #expect(throws: expected) { try await publisher.publish(edition) { _ in } }
        let snapshot = await mock.snapshot()
        #expect(snapshot.writeCount == 0)
    }
}

@Test func detectsConcurrentChangesBeforeAndDuringTheRefUpdate() async throws {
    for mode in [MockGitHub.Mode.changedHead, .racedUpdate] {
        let mock = MockGitHub(mode)
        let publisher = try makePublisher(mock)
        let edition = try site()
        await #expect(throws: PagesError.conflict) { try await publisher.publish(edition) { _ in } }
        let snapshot = await mock.snapshot()
        #expect(!snapshot.refUpdated)
        if mode == .changedHead { #expect(!snapshot.refIsNonForcing) }
        if mode == .racedUpdate { #expect(snapshot.refIsNonForcing) }
    }
}

@Test func checksTheRemoteHeadAfterLosingTheUpdateResponse() async throws {
    let mock = MockGitHub(.lostResponse)
    let publisher = try makePublisher(mock)
    let receipt = try await publisher.publish(site()) { _ in }
    #expect(receipt.commit == revision)
    #expect(await mock.snapshot().refUpdated)
}

@Test func identicalSiteKeepsTheExistingCommit() async throws {
    let mock = MockGitHub(.sameEdition)
    let publisher = try makePublisher(mock)
    let receipt = try await publisher.publish(site()) { _ in }
    #expect(receipt.commit == initial)
    let snapshot = await mock.snapshot()
    #expect(!snapshot.refUpdated)
    #expect(!snapshot.rootUpdateIsScoped)
}

@Test func resumesAStagedUploadAfterAnExplicitRateLimitWithoutResendingTheBlob() async throws {
    let mock = MockGitHub(.limitedTreeOnce)
    let publisher = try makePublisher(mock)
    let edition = try site()
    await #expect(throws: PagesError.rateLimit) { try await publisher.publish(edition) { _ in } }
    let interrupted = await mock.snapshot()
    #expect(!interrupted.refUpdated)
    #expect(interrupted.uploadedBytes.count == 1)

    let receipt = try await publisher.publish(edition) { _ in }
    #expect(receipt.commit == revision)
    let completed = await mock.snapshot()
    #expect(completed.uploadedBytes.count == 1)
    #expect(receipt.uploadedBytes == edition.byteCount - interrupted.uploadedBytes.reduce(0) { $0 + $1.count })
}

@Test func deploymentStatusOnlyTracksTheCommitInTheReceipt() async throws {
    let mock = MockGitHub()
    let publisher = try makePublisher(mock)
    let receipt = try await publisher.publish(site()) { _ in }
    #expect(try await publisher.buildStatus(for: receipt) == .waiting)
    await mock.setBuild(commit: revision, status: "errored")
    #expect(try await publisher.buildStatus(for: receipt) == .failed)
    await mock.setBuild(commit: revision, status: "built")
    #expect(try await publisher.buildStatus(for: receipt) == .published)
}

@Test func rejectsProgramRepositoryAndUserSiteConfigurations() {
    for name in ["Dream-Atlas", "owner-for-tests.github.io", "..", "Bad/Path", "redirect%2fother"] {
        #expect(throws: DecodingError.self) {
            _ = try JSONDecoder().decode(PagesDestination.self, from: destinationJSON(repository: name))
        }
    }
    #expect(!PagesCredentials.isValid("token-clas sic"))
    #expect(!PagesCredentials.isValid("github_pat_test\r\ninjection"))
}

private func destinationJSON(repository: String = "Synthetic-Blog") -> Data {
    Data(#"{"owner":"owner-for-tests","repository":"\#(repository)","repositoryID":12,"requestTimeoutSeconds":20}"#.utf8)
}

private func makePublisher(_ mock: MockGitHub, limits: PagesEditionLimits = .github) throws -> PagesPublisher {
    let destination = try JSONDecoder().decode(PagesDestination.self, from: destinationJSON())
    return PagesPublisher(destination: destination, token: fixtureToken, limits: limits, send: { try await mock.send($0) })
}

private func site(images: [DreamImage] = [], archive: [BlogArchiveEntry] = []) throws -> BlogSite {
    let draft = DreamDraft(title: "Synthetic Dream", body: "A test #story", images: images)
    let entry = DreamEntry(id: UUID(), dream: draft, revision: 1)
    var renderer = try BlogRenderer(title: "Synthetic edition", language: .english, limits: .defaults)
    try renderer.append(BlogPost(saved: entry))
    return try renderer.finish(archive: archive)
}

private actor CapturedProgress {
    private(set) var values: [PagesProgress] = []

    func record(_ value: PagesProgress) { values.append(value) }
}

private actor MockGitHub {
    enum Mode {
        case normal, wrongID, wrongSource, wrongHost, unknownFile, symlink, missingMarker
        case customDomain, missingCNAME, mismatchedCNAME, linkedCNAME, mismatchedDomainURL, unconfiguredCNAME
        case changedHead, racedUpdate, lostResponse, sameEdition, limitedTreeOnce
    }

    struct Snapshot: Sendable {
        var refUpdated = false
        var rootUpdateIsScoped = false
        var refIsNonForcing = false
        var includesOnlyGitHubRequests = true
        var hasExactText = false
        var article = ""
        var preservedDomainBlob = false
        var paths: Set<String> = []
        var uploadedBytes: [Data] = []
        var writeCount = 0
        var requestCount = 0
    }

    let mode: Mode
    private var result = Snapshot()
    private var custom: Bool {
        [.customDomain, .missingCNAME, .mismatchedCNAME, .linkedCNAME, .mismatchedDomainURL].contains(mode)
    }
    private var domainBytes: Data {
        Data((mode == .mismatchedCNAME ? "elsewhere.example.test\n" : "dreams.example.test\n").utf8)
    }
    private var refReads = 0
    private var didLimit = false
    private var buildCommit = initial
    private var buildStatus = "built"

    init(_ mode: Mode = .normal) { self.mode = mode }
    func snapshot() -> Snapshot { result }

    func setBuild(commit: String, status: String) {
        buildCommit = commit
        buildStatus = status
    }

    func send(_ request: URLRequest) throws -> PagesHTTPResponse {
        result.requestCount += 1
        let url = try #require(request.url)
        let method = try #require(request.httpMethod)
        let prefix = "/repos/\(repositoryName)"
        result.includesOnlyGitHubRequests = result.includesOnlyGitHubRequests && url.scheme == "https"
            && url.host == "api.github.com" && url.path.hasPrefix(prefix)
            && request.value(forHTTPHeaderField: "Authorization") == "Bearer \(fixtureToken)"
        let path = String(url.path.dropFirst(prefix.count))
        if method != "GET" { result.writeCount += 1 }

        switch (method, path) {
        case ("GET", ""):
            return try response(["id": mode == .wrongID ? 13 : 12, "default_branch": "main",
                                 "full_name": repositoryName, "fork": false, "archived": false,
                                 "owner": ["id": 4321, "login": "owner-for-tests"]])
        case ("GET", "/pages"):
            var url = mode == .wrongHost ? "https://example.test/Synthetic-Blog/" : "https://owner-for-tests.github.io/Synthetic-Blog/"
            if custom { url = mode == .mismatchedDomainURL ? "https://elsewhere.example.test/" : "https://dreams.example.test/" }
            let branch = mode == .wrongSource ? "gh-pages" : "main"
            var pages: [String: Any] = ["build_type": "legacy", "public": true, "html_url": url,
                                        "source": ["path": "/docs", "branch": branch]]
            if custom { pages["cname"] = "dreams.example.test" }
            return try response(pages)
        case ("GET", "/git/ref/heads/main"):
            refReads += 1
            let head = result.refUpdated || (mode == .changedHead && refReads > 1) ? revision : initial
            return try response(["object": ["sha": head]])
        case ("GET", "/git/commits/\(initial)"):
            return try response(["tree": ["sha": root]])
        case ("GET", "/git/trees/\(root)"):
            return try tree(sha: root, files: [["path": "docs", "type": "tree", "mode": "040000", "sha": oldEdition]])
        case ("GET", "/git/trees/\(oldEdition)"):
            var files: [[String: Any]] = [item(path: "posts/obsolete.html", sha: initial, mode: mode == .symlink ? "120000" : "100644")]
            if (custom && mode != .missingCNAME) || mode == .unconfiguredCNAME {
                files.append(["path": "CNAME", "mode": mode == .linkedCNAME ? "120000" : "100644",
                              "sha": PagesPublisher.blobSHA(domainBytes), "type": "blob", "size": domainBytes.count])
            }
            if mode != .missingMarker {
                files.append(item(path: ".nojekyll", sha: PagesPublisher.blobSHA(Data())))
            }
            if mode == .unknownFile { files.append(item(path: "notes.txt", sha: initial)) }
            return try tree(sha: oldEdition, files: files)
        case ("GET", "/git/blobs/\(PagesPublisher.blobSHA(domainBytes))"):
            return try response(["sha": PagesPublisher.blobSHA(domainBytes), "size": domainBytes.count,
                                 "encoding": "base64", "content": domainBytes.base64EncodedString()])
        case ("POST", "/git/blobs"):
            let object = try body(request)
            let content = try #require(object["content"] as? String)
            let data = try #require(Data(base64Encoded: content))
            #expect(object["encoding"] as? String == "base64")
            result.uploadedBytes.append(data)
            return try response(["sha": PagesPublisher.blobSHA(data)])
        case ("POST", "/git/trees"):
            if mode == .limitedTreeOnce && !didLimit {
                didLimit = true
                return PagesHTTPResponse(data: Data(), status: 429)
            }
            let object = try body(request)
            let entries = try #require(object["tree"] as? [[String: String]])
            if let base = object["base_tree"] as? String {
                result.rootUpdateIsScoped = base == root && entries == [
                    ["path": "docs", "sha": newEdition, "type": "tree", "mode": "040000"]
                ]
                return try response(["sha": newRoot])
            }
            result.paths = Set(entries.compactMap { $0["path"] })
            let cname = entries.first { $0["path"] == "CNAME" }
            result.preservedDomainBlob = cname?["sha"] == PagesPublisher.blobSHA(domainBytes)
                && cname?["content"] == nil
            let article = entries.first { $0["path"] == "posts/synthetic-dream.html" }?["content"] ?? ""
            result.article = article
            let home = entries.first { $0["path"] == "index.html" }?["content"] ?? ""
            result.hasExactText = article.contains("A test story") && home.contains("A test story")
                && !article.contains("A test #story") && !home.contains("A test #story")
            return try response(["sha": mode == .sameEdition ? oldEdition : newEdition])
        case ("POST", "/git/commits"):
            let object = try body(request)
            #expect(object["tree"] as? String == newRoot)
            #expect(object["parents"] as? [String] == [initial])
            #expect((object["committer"] as? [String: String])?["email"] == "4321+owner-for-tests@users.noreply.github.com")
            return try response(["sha": revision])
        case ("PATCH", "/git/refs/heads/main"):
            let object = try body(request)
            result.refIsNonForcing = (object["force"] as? Bool == false && object["sha"] as? String == revision)
            if mode == .racedUpdate { return PagesHTTPResponse(data: Data(), status: 422) }
            result.refUpdated = true
            if mode == .lostResponse { throw URLError(.networkConnectionLost) }
            return try response(["object": ["sha": revision]])
        case ("GET", "/pages/builds"):
            return try response([["commit": oldEdition, "status": "built", "updated_at": "2025-12-31T23:59:59Z"]])
        case ("GET", "/pages/builds/latest"):
            return try response(["commit": buildCommit, "status": buildStatus])
        default: return PagesHTTPResponse(data: Data(), status: 404)
        }
    }

    private func body(_ request: URLRequest) throws -> [String: Any] {
        let data = try #require(request.httpBody)
        return try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private func item(path: String, sha: String, mode: String = "100644") -> [String: String] {
        ["path": path, "type": "blob", "mode": mode, "sha": sha]
    }

    private func tree(sha: String, files: [[String: Any]]) throws -> PagesHTTPResponse {
        try response(["sha": sha, "truncated": false, "tree": files])
    }

    private func response(_ value: Any) throws -> PagesHTTPResponse {
        try PagesHTTPResponse(data: JSONSerialization.data(withJSONObject: value), status: 200)
    }
}
