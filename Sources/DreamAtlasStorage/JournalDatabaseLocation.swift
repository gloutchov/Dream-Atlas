import Darwin
import Foundation

struct JournalDatabaseLocations: Codable {
    var active: DatabaseLocation?
    var pending: FolderBookmark?

    struct DatabaseLocation: Codable {
        var parent: FolderBookmark
        let folderName: String

        func directory(in parent: URL) throws -> URL {
            let name = JournalArchive.directoryName
            if folderName != name {
                let prefix = name + " "
                guard folderName.hasPrefix(prefix), let number = Int(folderName.dropFirst(prefix.count)),
                      (2...1000).contains(number), folderName == prefix + String(number) else {
                    throw JournalDatabaseSettingsError.unavailable
                }
            }
            return parent.appendingPathComponent(folderName, isDirectory: true)
        }
    }
}

struct FolderBookmark: Codable, Equatable {
    let path: String
    private let data: Data
    private let securityScoped: Bool

    init(folder: URL, securityScoped: Bool) throws {
        path = folder.path
        self.securityScoped = securityScoped
        data = try folder.bookmarkData(options: securityScoped ? [.withSecurityScope] : [])
    }

    func resolve() throws -> (access: JournalFolderAccess, refreshed: FolderBookmark) {
        var stale = false
        var options: URL.BookmarkResolutionOptions = [.withoutUI, .withoutMounting]
        if securityScoped { options.insert(.withSecurityScope) }
        let folder = try URL(resolvingBookmarkData: data, options: options, bookmarkDataIsStale: &stale)
        let access = try JournalFolderAccess(folder, requiresSecurityScope: securityScoped)
        let refreshed = stale ? (try? FolderBookmark(folder: folder, securityScoped: securityScoped)) : nil
        return (access, refreshed ?? self)
    }
}

final class JournalFolderAccess {
    let folder: URL
    private let granted: Bool

    init(_ folder: URL, requiresSecurityScope: Bool = false) throws {
        guard folder.isFileURL else { throw JournalDatabaseSettingsError.invalidFolder }
        let granted = folder.startAccessingSecurityScopedResource()
        guard granted || !requiresSecurityScope else { throw JournalDatabaseSettingsError.unavailable }
        self.folder = folder
        self.granted = granted
    }

    deinit { if granted { folder.stopAccessingSecurityScopedResource() } }

    func validate(local: Bool) throws {
        let properties = try folder.resourceValues(forKeys: [.isDirectoryKey, .volumeIsLocalKey])
        guard properties.isDirectory == true else { throw JournalDatabaseSettingsError.invalidFolder }
        if local, properties.volumeIsLocal != true { throw JournalDatabaseSettingsError.notLocal }
    }
}

struct JournalLocationFile {
    private static let maximumBytes = 256 * 1024
    let directory: URL

    private var url: URL { directory.appendingPathComponent("database-location.plist") }

    func read() throws -> JournalDatabaseLocations {
        let descriptor = open(url.path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK)
        if descriptor < 0, errno == ENOENT { return JournalDatabaseLocations() }
        guard descriptor >= 0 else { throw JournalDatabaseSettingsError.unavailable }
        let file = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        var attributes = stat()
        guard fstat(descriptor, &attributes) == 0, JournalArchive.isOwnedFile(attributes),
              attributes.st_mode & 0o077 == 0,
              (1...Int64(Self.maximumBytes)).contains(attributes.st_size),
              let data = try file.read(upToCount: Self.maximumBytes + 1), data.count == attributes.st_size else {
            throw JournalDatabaseSettingsError.unavailable
        }
        return try PropertyListDecoder().decode(JournalDatabaseLocations.self, from: data)
    }

    func write(_ value: JournalDatabaseLocations) throws {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        let data = try encoder.encode(value)
        guard data.count <= Self.maximumBytes else { throw JournalDatabaseSettingsError.unavailable }

        let staging = directory.appendingPathComponent(".database-location-\(UUID().uuidString)")
        let descriptor = open(staging.path, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard descriptor >= 0 else { throw JournalDatabaseSettingsError.unavailable }
        let file = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        defer { try? file.close(); _ = unlink(staging.path) }
        try file.write(contentsOf: data)
        try file.synchronize()
        try file.close()
        guard rename(staging.path, url.path) == 0 else { throw JournalDatabaseSettingsError.unavailable }
    }
}
