import CryptoKit
import DreamAtlasBranding
import DreamAtlasCore
import Foundation

package enum BlogRenderer {
    package static let titleLimit = 120

    package static func render(
        title: String, posts: [BlogPost], language: InterfaceLanguage, limits: BlogLimits
    ) throws -> BlogSite {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, title.count <= titleLimit else { throw BlogError.invalidTitle }
        guard !posts.isEmpty else { throw BlogError.noPosts }
        guard posts.count <= limits.postCount else { throw BlogError.tooManyPosts }

        var files = SiteFiles(byteLimit: limits.siteBytes)
        let css = Data(blogCSS.utf8)
        let stylePath = "styles/site-\(fingerprint(css)).css"
        try files.add(stylePath, file: BlogFile(format: .css, data: css))
        var logoPath: String?
        if let source = DreamAtlasArtwork.logo {
            let logo: Data
            do { logo = try DreamImageImporter.publicDerivative(of: source) }
            catch { throw BlogError.invalidImage }
            let path = "assets/dream-atlas-logo-\(fingerprint(logo)).png"
            try files.add(path, file: BlogFile(format: .png, data: logo))
            logoPath = path
        }
        var usedSlugs: Set<String> = []
        var cards: [String] = []
        let html = BlogHTML(title: title, language: language, stylePath: stylePath)
        let newestFirst = posts.sorted { $0.date > $1.date }
        for (index, post) in newestFirst.enumerated() {
            try Task.checkCancellation()
            let base = BlogPath.slug(post.title, fallback: "dream")
            var slug = base
            var suffix = 2
            while !usedSlugs.insert(slug).inserted {
                slug = "\(base)-\(suffix)"
                suffix += 1
            }

            var pictures: [UUID: BlogPicture] = [:]
            for (index, image) in post.images.enumerated() {
                try Task.checkCancellation()
                let data: Data
                do { data = try DreamImageImporter.publicDerivative(of: image.data) }
                catch { throw BlogError.invalidImage }
                let format: BlogFile.Format = data.starts(with: [137, 80, 78, 71, 13, 10, 26, 10]) ? .png : .jpg
                let path = "assets/\(slug)-\(index + 1).\(format.rawValue)"
                try files.add(path, file: BlogFile(format: format, data: data))
                pictures[image.id] = BlogPicture(path: path, caption: image.caption)
            }

            let path = "posts/\(slug).html"
            let story = post.story.withoutHashtagMarkers
            let article = html.article(post, story: story, pictures: pictures)
            try files.add(path, text: article, format: .html)
            let cover = post.story.runs.lazy.compactMap { run -> BlogPicture? in
                guard case let .image(id) = run else { return nil }
                return pictures[id]
            }.first
            cards.append(html.card(post, story: story, path: path, cover: cover, featured: index == 0))
        }
        let featured = cards.removeFirst()
        try files.add(BlogSite.homePath, text: html.home(featured: featured, cards: cards, logoPath: logoPath), format: .html)
        return BlogSite(files: files.contents, folderName: BlogPath.slug(title, fallback: "dream-atlas") + "-blog",
                        title: title, postTitles: newestFirst.map(\.title), logoPath: logoPath)
    }

    private static func fingerprint(_ data: Data) -> String {
        SHA256.hash(data: data).prefix(8).map { String(format: "%02x", $0) }.joined()
    }
}

struct BlogPicture {
    let path: String
    let caption: String
}

private struct SiteFiles {
    let byteLimit: Int
    private(set) var contents: [String: BlogFile] = [:]
    private var bytes = 0

    init(byteLimit: Int) { self.byteLimit = byteLimit }

    mutating func add(_ path: String, text: String, format: BlogFile.Format) throws {
        try add(path, file: BlogFile(format: format, data: Data(text.utf8)))
    }

    mutating func add(_ path: String, file: BlogFile) throws {
        guard BlogPath.components(of: path) != nil, contents[path] == nil else { throw BlogError.invalidPath }
        guard file.data.count <= byteLimit - bytes else { throw BlogError.sizeLimit }
        contents[path] = file
        bytes += file.data.count
    }
}
