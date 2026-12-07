import Darwin
import DreamAtlasCore
import Foundation

package enum GitPagesImport {
    private static let maximumConfigBytes = 64 * 1024

    /// A regular clone keeps this file inside the directory selected by the user.
    /// Open each component relative to that directory so metadata cannot redirect the read.
    package static func repository(in folder: URL) -> PagesRepository? {
        guard folder.isFileURL else { return nil }
        let accessed = folder.startAccessingSecurityScopedResource()
        defer { if accessed { folder.stopAccessingSecurityScopedResource() } }

        let root = open(folder.path, O_RDONLY | O_DIRECTORY | O_CLOEXEC)
        guard root >= 0 else { return nil }
        defer { close(root) }
        let git = openat(root, ".git", O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
        guard git >= 0 else { return nil }
        defer { close(git) }
        let config = openat(git, "config", O_RDONLY | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC)
        guard config >= 0 else { return nil }
        let file = FileHandle(fileDescriptor: config, closeOnDealloc: true)
        defer { try? file.close() }

        var info = stat()
        guard fstat(config, &info) == 0, info.st_mode & S_IFMT == S_IFREG,
              (1...Int64(maximumConfigBytes)).contains(info.st_size),
              let data = try? file.read(upToCount: maximumConfigBytes + 1), data.count <= maximumConfigBytes,
              let text = String(data: data, encoding: .utf8) else { return nil }
        return repository(inConfig: text)
    }

    static func repository(inConfig text: String) -> PagesRepository? {
        var inOrigin = false
        var origin: String?
        for line in text.split(whereSeparator: \.isNewline) {
            let line = line.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("[") {
                inOrigin = line.wholeMatch(of: #/\[(?i:remote)\s+"origin"\]\s*(?:[#;].*)?/#) != nil
                continue
            }
            guard inOrigin, let match = line.wholeMatch(of: #/(?i:url)\s*=\s*(.*)/#) else { continue }
            guard origin == nil else { return nil }
            let value = match.1
            if let quoted = value.wholeMatch(of: #/"([^"\\]*)"\s*(?:[#;].*)?/#) {
                origin = String(quoted.1)
            } else if let unquoted = value.wholeMatch(of: #/([^\s#;"\\]+)\s*(?:[#;].*)?/#) {
                origin = String(unquoted.1)
            } else {
                return nil
            }
        }
        guard let origin else { return nil }
        return repository(inRemote: origin)
    }

    private static func repository(inRemote remote: String) -> PagesRepository? {
        let path: String
        if let ssh = remote.wholeMatch(of: #/git@(?i:github\.com):([^\s]+)/#) {
            path = String(ssh.1)
        } else {
            guard let url = URLComponents(string: remote), url.host?.lowercased() == "github.com",
                  url.password == nil, url.query == nil, url.fragment == nil,
                  url.percentEncodedPath.hasPrefix("/") else { return nil }
            switch url.scheme?.lowercased() {
            case "https" where url.user == nil && (url.port == nil || url.port == 443): break
            case "ssh" where url.user == "git" && (url.port == nil || url.port == 22): break
            default: return nil
            }
            path = String(url.percentEncodedPath.dropFirst())
        }
        let components = path.split(separator: "/", omittingEmptySubsequences: false)
        guard components.count == 2 else { return nil }
        let repository = components[1]
        let name = repository.hasSuffix(".git") ? repository.dropLast(4) : repository
        return PagesRepository(owner: String(components[0]), repository: String(name))
    }
}
