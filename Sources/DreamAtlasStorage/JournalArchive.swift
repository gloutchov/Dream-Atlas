import Darwin
import DreamAtlasCore
import Foundation

final class JournalArchive {
    static let directoryName = "Dream Atlas"
    static let databaseName = "journal.store"

    let directory: URL
    let database: URL
    private let descriptor: Int32

    convenience init(applicationSupport: URL) throws {
        let directory = applicationSupport.resolvingSymlinksInPath()
            .appendingPathComponent(Self.directoryName, isDirectory: true)
        guard mkdir(directory.path, 0o700) == 0 || errno == EEXIST else { throw JournalError.archiveUnavailable }
        try self.init(directory: directory, requiresDatabase: false)
    }

    init(directory: URL, requiresDatabase: Bool = true) throws {
        var attributes = stat()
        guard lstat(directory.path, &attributes) == 0,
              (attributes.st_mode & S_IFMT) == S_IFDIR,
              attributes.st_uid == geteuid(),
              (attributes.st_mode & 0o077) == 0 else { throw JournalError.archiveUnavailable }

        let lockPath = directory.appendingPathComponent("journal.lock").path(percentEncoded: false)
        let descriptor = Darwin.open(lockPath, O_CREAT | O_RDWR | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard descriptor >= 0 else { throw JournalError.archiveUnavailable }
        do {
            guard fstat(descriptor, &attributes) == 0, Self.isOwnedFile(attributes) else {
                throw JournalError.archiveUnavailable
            }
            guard flock(descriptor, LOCK_EX | LOCK_NB) == 0 else {
                throw errno == EWOULDBLOCK ? JournalError.archiveInUse : JournalError.archiveUnavailable
            }
            try Self.validateDatabase(in: directory, requiresDatabase: requiresDatabase)
        } catch {
            Darwin.close(descriptor)
            throw error
        }

        self.directory = directory
        database = directory.appendingPathComponent(Self.databaseName)
        self.descriptor = descriptor
    }

    deinit { Darwin.close(descriptor) }

    static func validateDatabase(in directory: URL, requiresDatabase: Bool) throws {
        for suffix in ["", "-wal", "-shm", "-journal"] {
            let path = directory.appendingPathComponent(databaseName + suffix).path
            var attributes = stat()
            if lstat(path, &attributes) == 0 {
                guard isOwnedFile(attributes) else { throw JournalError.archiveUnavailable }
            } else if errno != ENOENT || (requiresDatabase && suffix.isEmpty) {
                throw JournalError.archiveUnavailable
            }
        }
    }

    static func isOwnedFile(_ attributes: stat) -> Bool {
        (attributes.st_mode & S_IFMT) == S_IFREG && attributes.st_uid == geteuid() && attributes.st_nlink == 1
    }
}
