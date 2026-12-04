import Darwin
import DreamAtlasCore
import Foundation

final class JournalArchive {
    static let directoryName = "Dream Atlas"
    static let databaseName = "journal.store"

    let database: URL
    private let descriptor: Int32

    init(applicationSupport: URL) throws {
        let directory = applicationSupport.resolvingSymlinksInPath()
            .appendingPathComponent(Self.directoryName, isDirectory: true)
        let directoryPath = directory.path(percentEncoded: false)
        guard mkdir(directoryPath, 0o700) == 0 || errno == EEXIST else { throw JournalError.archiveUnavailable }

        var attributes = stat()
        guard lstat(directoryPath, &attributes) == 0,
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
            for suffix in ["", "-wal", "-shm", "-journal"] {
                let path = directory.appendingPathComponent(Self.databaseName + suffix).path(percentEncoded: false)
                if lstat(path, &attributes) == 0 {
                    guard Self.isOwnedFile(attributes) else { throw JournalError.archiveUnavailable }
                } else if errno != ENOENT {
                    throw JournalError.archiveUnavailable
                }
            }
        } catch {
            Darwin.close(descriptor)
            throw error
        }

        database = directory.appendingPathComponent(Self.databaseName)
        self.descriptor = descriptor
    }

    deinit { Darwin.close(descriptor) }

    private static func isOwnedFile(_ attributes: stat) -> Bool {
        (attributes.st_mode & S_IFMT) == S_IFREG && attributes.st_uid == geteuid() && attributes.st_nlink == 1
    }
}
