import Darwin
import Foundation
import SQLite3

enum JournalDatabaseSnapshot {
    enum Purpose: Sendable { case relocation, backup }

    static func create(from source: URL, in parent: URL, for purpose: Purpose) throws -> URL {
        try JournalArchive.validateDatabase(in: source.deletingLastPathComponent(), requiresDatabase: true)
        let staging = parent.appendingPathComponent(".dream-atlas-\(UUID().uuidString)", isDirectory: true)
        guard mkdir(staging.path, 0o700) == 0 else { throw JournalDatabaseSettingsError.copyFailed }
        var installed = false
        defer { if !installed { try? FileManager.default.removeItem(at: staging) } }
        var attributes = stat()
        guard lstat(staging.path, &attributes) == 0, attributes.st_uid == geteuid(),
              (attributes.st_mode & S_IFMT) == S_IFDIR, (attributes.st_mode & 0o077) == 0 else {
            throw JournalDatabaseSettingsError.copyFailed
        }

        try copyDatabase(from: source, to: staging.appendingPathComponent(JournalArchive.databaseName))
        // The WAL index can linger on macOS even after switching to DELETE mode and closing SQLite.
        let index = staging.appendingPathComponent(JournalArchive.databaseName + "-shm")
        guard unlink(index.path) == 0 || errno == ENOENT,
              try FileManager.default.contentsOfDirectory(atPath: staging.path) == [JournalArchive.databaseName] else {
            throw JournalDatabaseSettingsError.copyFailed
        }
        let name = switch purpose {
        case .relocation: JournalArchive.directoryName
        case .backup: "\(JournalArchive.directoryName) Backup \(Date().ISO8601Format().replacingOccurrences(of: ":", with: "-"))"
        }
        for number in 1...1000 {
            let folder = parent.appendingPathComponent(number == 1 ? name : "\(name) \(number)", isDirectory: true)
            if renamex_np(staging.path, folder.path, UInt32(RENAME_EXCL)) == 0 {
                installed = true
                return folder
            }
            guard errno == EEXIST else { throw JournalDatabaseSettingsError.copyFailed }
        }
        throw JournalDatabaseSettingsError.copyFailed
    }

    private static func copyDatabase(from source: URL, to destination: URL) throws {
        let file = open(destination.path, O_CREAT | O_EXCL | O_WRONLY | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard file >= 0 else { throw JournalDatabaseSettingsError.copyFailed }
        var attributes = stat()
        let isPrivate = fstat(file, &attributes) == 0 && JournalArchive.isOwnedFile(attributes) && attributes.st_mode & 0o077 == 0
        close(file)
        guard isPrivate else { throw JournalDatabaseSettingsError.copyFailed }

        let original = try connect(source, mode: SQLITE_OPEN_READONLY)
        defer { sqlite3_close(original) }
        let copy = try connect(destination, mode: SQLITE_OPEN_READWRITE)
        defer { sqlite3_close(copy) }

        guard let backup = sqlite3_backup_init(copy, "main", original, "main") else {
            throw JournalDatabaseSettingsError.copyFailed
        }
        let result = sqlite3_backup_step(backup, -1)
        let finish = sqlite3_backup_finish(backup)
        guard result == SQLITE_DONE, finish == SQLITE_OK else { throw JournalDatabaseSettingsError.copyFailed }

        // Publish a standalone file that can be restored without WAL sidecars.
        try requireValue("delete", for: "PRAGMA journal_mode=DELETE", on: copy)
        try requireValue("ok", for: "PRAGMA quick_check(1)", on: copy)
    }

    private static func connect(_ url: URL, mode: Int32) throws -> OpaquePointer {
        // macOS may expose the same parent through aliases such as /var and /private/var.
        // Resolve the parent while letting SQLite reject a link at the database itself.
        guard let parent = realpath(url.deletingLastPathComponent().path, nil) else {
            throw JournalDatabaseSettingsError.copyFailed
        }
        defer { free(parent) }
        let path = URL(fileURLWithPath: String(cString: parent), isDirectory: true)
            .appendingPathComponent(url.lastPathComponent).path
        var connection: OpaquePointer?
        let status = sqlite3_open_v2(path, &connection, mode | SQLITE_OPEN_NOFOLLOW, nil)
        guard status == SQLITE_OK, let connection else {
            sqlite3_close(connection)
            throw JournalDatabaseSettingsError.copyFailed
        }
        sqlite3_busy_timeout(connection, 5_000)
        return connection
    }

    private static func requireValue(_ expected: String, for query: String, on connection: OpaquePointer) throws {
        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        guard sqlite3_prepare_v2(connection, query, -1, &statement, nil) == SQLITE_OK,
              sqlite3_step(statement) == SQLITE_ROW,
              let value = sqlite3_column_text(statement, 0),
              String(cString: value) == expected,
              sqlite3_step(statement) == SQLITE_DONE else {
            throw JournalDatabaseSettingsError.copyFailed
        }
    }
}
