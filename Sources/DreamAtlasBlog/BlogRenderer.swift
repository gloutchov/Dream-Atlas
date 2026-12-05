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
        try files.add("styles/site.css", text: blogCSS, format: .css)
        var usedSlugs: Set<String> = []
        var cards: [String] = []
        let html = BlogHTML(title: title, language: language)
        for post in posts {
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
                do { data = try DreamImageImporter.publicDerivative(of: image) }
                catch { throw BlogError.invalidImage }
                let format: BlogFile.Format = data.starts(with: [137, 80, 78, 71, 13, 10, 26, 10]) ? .png : .jpg
                let path = "assets/\(slug)-\(index + 1).\(format.rawValue)"
                try files.add(path, file: BlogFile(format: format, data: data))
                pictures[image.id] = BlogPicture(path: path, caption: image.caption)
            }

            let path = "posts/\(slug).html"
            let article = html.article(post, pictures: pictures)
            try files.add(path, text: article, format: .html)
            let cover = post.story.runs.lazy.compactMap { run -> BlogPicture? in
                guard case let .image(id) = run else { return nil }
                return pictures[id]
            }.first
            cards.append(html.card(post, path: path, cover: cover))
        }
        try files.add(BlogSite.homePath, text: html.home(cards: cards), format: .html)
        return BlogSite(files: files.contents, folderName: BlogPath.slug(title, fallback: "dream-atlas") + "-blog")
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
