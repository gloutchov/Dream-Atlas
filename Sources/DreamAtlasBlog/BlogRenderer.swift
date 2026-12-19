import CryptoKit
import DreamAtlasBranding
import DreamAtlasCore
import Foundation

package struct BlogRenderer {
    package static let titleLimit = 120

    private let limits: BlogLimits
    private let workspace: BlogWorkspace
    private let home: BlogHomeWriter
    private let html: BlogHTML
    private var files: [String: BlogFile] = [:]
    private var usedSlugs: Set<String> = []
    private var posts: [BlogPublicationPost] = []

    package init(title: String, language: InterfaceLanguage, limits: BlogLimits,
                 siteURL: String = "",
                 workspaceParent: URL = FileManager.default.temporaryDirectory) throws {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, title.count <= Self.titleLimit else { throw BlogError.invalidTitle }
        let siteURL = try Self.validatedSiteURL(siteURL)

        self.limits = limits
        workspace = try BlogWorkspace(parent: workspaceParent, diskReserveBytes: limits.diskReserveBytes)
        let css = Data(blogCSS.utf8)
        let stylePath = "styles/site-\(Self.fingerprint(css)).css"
        let logoPath: String?
        files[stylePath] = try workspace.write(css, path: stylePath, format: .css)
        if let source = DreamAtlasArtwork.logo {
            let logo: Data
            do { logo = try DreamImageImporter.publicDerivative(of: source) }
            catch { throw BlogError.invalidImage }
            let path = "assets/dream-atlas-logo-\(Self.fingerprint(logo)).png"
            files[path] = try workspace.write(logo, path: path, format: .png)
            logoPath = path
        } else {
            logoPath = nil
        }
        html = BlogHTML(title: title, language: language, stylePath: stylePath, logoPath: logoPath, siteURL: siteURL)
        home = try workspace.openHome()
        try home.append(html.homeStart())
    }

    private static func validatedSiteURL(_ value: String) throws -> URL? {
        let text = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        guard let url = StoryWebLink.url(text), url.scheme?.lowercased() == "https" else {
            throw BlogError.invalidSiteURL
        }
        return url
    }

    // The caller supplies saved posts in newest-first order and releases each one after processing.
    package mutating func append(_ post: BlogPost) throws {
        try Task.checkCancellation()
        let slug = nextSlug(for: post.title)
        var pictures: [UUID: BlogPicture] = [:]
        for (index, image) in post.images.enumerated() {
            pictures[image.id] = try autoreleasepool {
                try writePicture(image, stem: "assets/\(slug)-\(index + 1)")
            }
        }

        let path = "posts/\(slug).html"
        let story = post.story.withoutHashtagMarkers
        let article = Data(html.article(post, story: story, pictures: pictures).utf8)
        files[path] = try workspace.write(article, path: path, format: .html)
        let cover = post.story.runs.lazy.compactMap { run -> BlogPicture? in
            guard case let .image(id) = run else { return nil }
            return pictures[id]
        }.first
        if posts.count == 1 { try home.append(html.homeListStart) }
        try home.append(html.card(post, story: story, path: path, cover: cover, featured: posts.isEmpty))
        posts.append(BlogPublicationPost(id: post.id, title: post.title))
    }

    package consuming func finish(archive: [BlogArchiveEntry] = []) throws -> BlogSite {
        guard !posts.isEmpty else { throw BlogError.noPosts }
        if !archive.isEmpty {
            let page = Data(html.archive(archive).utf8)
            files[BlogSite.archivePath] = try workspace.write(page, path: BlogSite.archivePath, format: .html)
        }
        try home.append(html.homeEnd(postCount: posts.count, hasArchive: !archive.isEmpty))
        files[BlogSite.homePath] = try home.finish()
        return BlogSite(files: files, folderName: BlogPath.slug(html.title, fallback: "dream-atlas") + "-blog",
                        title: html.title, postTitles: posts.map(\.title), logoPath: html.logoPath,
                        diskReserveBytes: limits.diskReserveBytes, publicationPosts: posts, archivedPostCount: archive.count)
    }

    private mutating func nextSlug(for title: String) -> String {
        let base = BlogPath.slug(title, fallback: "dream")
        var slug = base
        var suffix = 2
        while !usedSlugs.insert(slug).inserted {
            slug = "\(base)-\(suffix)"
            suffix += 1
        }
        return slug
    }

    private mutating func writePicture(_ image: DreamImage, stem: String) throws -> BlogPicture {
        let encoder: BlogImageEncoder
        do { encoder = try BlogImageEncoder(data: image.data, limits: limits) }
        catch { throw BlogError.invalidImage }
        let desktop = try storePicture(Self.encodePicture(encoder, edge: limits.desktopImageEdge), stem: stem)
        var mobile: BlogPicture.Variant?
        if max(desktop.width, desktop.height) > limits.mobileImageEdge {
            let small = try Self.encodePicture(encoder, edge: limits.mobileImageEdge)
            if small.width < desktop.width { mobile = try storePicture(small, stem: stem + "-small") }
        }
        return BlogPicture(desktop: desktop, mobile: mobile, caption: image.caption)
    }

    private static func encodePicture(_ encoder: BlogImageEncoder, edge: Int) throws -> BlogImageEncoder.Encoded {
        do { return try encoder.encode(longestEdge: edge) }
        catch is CancellationError { throw CancellationError() }
        catch { throw BlogError.invalidImage }
    }

    private mutating func storePicture(_ encoded: BlogImageEncoder.Encoded, stem: String) throws -> BlogPicture.Variant {
        let path = "\(stem).\(encoded.format.rawValue)"
        files[path] = try workspace.write(encoded.data, path: path, format: encoded.format)
        return BlogPicture.Variant(path: path, width: encoded.width, height: encoded.height)
    }

    private static func fingerprint(_ data: Data) -> String {
        SHA256.hash(data: data).prefix(8).map { String(format: "%02x", $0) }.joined()
    }
}

struct BlogPicture {
    struct Variant {
        let path: String
        let width: Int
        let height: Int
    }

    let desktop: Variant
    let mobile: Variant?
    let caption: String

    func attributes(root: String, sizes: String) -> String {
        let source = "src=\"\(root)\(desktop.path)\" width=\"\(desktop.width)\" height=\"\(desktop.height)\""
        guard let mobile else { return source }
        return source + " srcset=\"\(root)\(mobile.path) \(mobile.width)w, \(root)\(desktop.path) \(desktop.width)w\" sizes=\"\(sizes)\""
    }
}
