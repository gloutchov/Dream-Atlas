import DreamAtlasCore
import Foundation

package enum BlogError: Error, Equatable {
    case noPosts, invalidTitle, invalidSiteURL, invalidImage, invalidPath, insufficientSpace, workspaceFailed, exportFailed
}

package struct BlogArchiveEntry: Equatable, Sendable {
    package let year: Int
    package let title: String

    package init(year: Int, title: String) {
        self.year = year
        self.title = title
    }
}

package struct BlogPublicationPost: Equatable, Sendable {
    package let id: UUID
    package let title: String

    package init(id: UUID, title: String) {
        self.id = id
        self.title = title
    }
}

package struct BlogPost: Sendable {
    let id: UUID
    let title: String
    let date: Date
    let story: StoryDocument
    let images: [DreamImage]

    package init(saved entry: DreamEntry) {
        id = entry.id
        title = entry.dream.title
        date = entry.dream.date
        story = entry.dream.story
        images = entry.dream.images
    }
}

package struct BlogFile: Sendable {
    package enum Format: String, Sendable {
        case html, css, jpg, png, webp

        package var mimeType: String {
            switch self {
            case .html: "text/html"
            case .css: "text/css"
            case .jpg: "image/jpeg"
            case .png: "image/png"
            case .webp: "image/webp"
            }
        }
    }

    package let format: Format
    package let byteCount: Int
    let url: URL
    private let workspace: BlogWorkspace

    init(format: Format, byteCount: Int, url: URL, workspace: BlogWorkspace) {
        self.format = format
        self.byteCount = byteCount
        self.url = url
        self.workspace = workspace
    }

    package func read() throws -> Data {
        let data = try Data(contentsOf: url, options: .mappedIfSafe)
        guard data.count == byteCount else { throw BlogError.workspaceFailed }
        return data
    }
}

package struct BlogSite: Sendable {
    package static let homePath = "index.html"
    package static let archivePath = "archive.html"
    package static let previewScheme = "dream-atlas-blog"
    package static let previewHost = "edition"

    package let files: [String: BlogFile]
    package let title: String
    package let postTitles: [String]
    package let publicationPosts: [BlogPublicationPost]
    package let archivedPostCount: Int
    package let byteCount: Int
    let folderName: String
    let logoPath: String?
    let diskReserveBytes: Int

    init(files: [String: BlogFile], folderName: String, title: String = "", postTitles: [String] = [],
         logoPath: String? = nil, diskReserveBytes: Int = 0,
         publicationPosts: [BlogPublicationPost] = [], archivedPostCount: Int = 0) {
        self.files = files
        self.folderName = folderName
        self.title = title
        self.postTitles = postTitles
        self.publicationPosts = publicationPosts
        self.archivedPostCount = archivedPostCount
        self.logoPath = logoPath
        self.diskReserveBytes = diskReserveBytes
        byteCount = files.values.reduce(0) { $0 + $1.byteCount }
    }

    package func previewFile(at url: URL) -> BlogFile? {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.scheme == Self.previewScheme, components.host == Self.previewHost,
              components.user == nil, components.password == nil, components.port == nil,
              components.query == nil, components.percentEncodedPath.hasPrefix("/") else { return nil }
        let path = String(components.percentEncodedPath.dropFirst())
        return files[path]
    }
}

enum BlogPath {
    static func slug(_ title: String, fallback: String) -> String {
        let folded = title.folding(options: [.diacriticInsensitive, .widthInsensitive, .caseInsensitive],
                                   locale: Locale(identifier: "en_US_POSIX"))
        let words = folded.split { character in
            !character.isASCII || !(character.isLetter || character.isNumber)
        }
        let slug = String(words.joined(separator: "-").prefix(54)).trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        return slug.isEmpty ? fallback : slug
    }

    static func components(of path: String) -> [String]? {
        let parts = path.split(separator: "/", omittingEmptySubsequences: false)
        guard !parts.isEmpty, parts.allSatisfy({ part in
            !part.isEmpty && part.first != "." && part.utf8.count <= 100 && part.allSatisfy {
                $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == ".")
            }
        }) else { return nil }
        return parts.map(String.init)
    }
}
