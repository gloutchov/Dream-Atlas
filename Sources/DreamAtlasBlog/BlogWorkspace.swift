import Darwin
import Foundation

final class BlogWorkspace: Sendable {
    let directory: URL
    let diskReserveBytes: Int

    init(parent: URL, diskReserveBytes: Int) throws {
        try Self.checkSpace(at: parent, writing: 0, reserve: diskReserveBytes)
        let directory = parent.appendingPathComponent("dream-atlas-blog-\(UUID().uuidString)", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false,
                                                    attributes: [.posixPermissions: 0o700])
        } catch { throw Self.writeError(error, fallback: .workspaceFailed) }
        self.directory = directory
        self.diskReserveBytes = diskReserveBytes
    }

    deinit { try? FileManager.default.removeItem(at: directory) }

    func write(_ data: Data, path: String, format: BlogFile.Format) throws -> BlogFile {
        try Task.checkCancellation()
        guard let parts = BlogPath.components(of: path) else { throw BlogError.invalidPath }
        let url = parts.reduce(directory) { $0.appendingPathComponent($1) }
        try Self.checkSpace(at: directory, writing: data.count, reserve: diskReserveBytes)
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url, options: [.withoutOverwriting])
        } catch { throw Self.writeError(error, fallback: .workspaceFailed) }
        return BlogFile(format: format, byteCount: data.count, url: url, workspace: self)
    }

    func openHome() throws -> BlogHomeWriter {
        let file = try write(Data(), path: BlogSite.homePath, format: .html)
        do { return try BlogHomeWriter(url: file.url, workspace: self) }
        catch { throw Self.writeError(error, fallback: .workspaceFailed) }
    }

    static func checkSpace(at directory: URL, writing bytes: Int, reserve: Int) throws {
        guard let attributes = try? FileManager.default.attributesOfFileSystem(forPath: directory.path),
              let available = (attributes[.systemFreeSize] as? NSNumber)?.int64Value else {
            throw BlogError.workspaceFailed
        }
        guard hasSpace(available: available, writing: bytes, reserve: reserve) else {
            throw BlogError.insufficientSpace
        }
    }

    static func hasSpace(available: Int64, writing bytes: Int, reserve: Int) -> Bool {
        available >= reserve && available - Int64(reserve) >= bytes
    }

    static func writeError(_ error: Error, fallback: BlogError) -> BlogError {
        if let blogError = error as? BlogError { return blogError }
        let reason = error as NSError
        if reason.domain == NSCocoaErrorDomain && reason.code == NSFileWriteOutOfSpaceError
            || reason.domain == NSPOSIXErrorDomain && [Int(ENOSPC), Int(EDQUOT)].contains(reason.code) {
            return .insufficientSpace
        }
        if let underlying = reason.userInfo[NSUnderlyingErrorKey] as? NSError,
           underlying.domain == NSPOSIXErrorDomain, [Int(ENOSPC), Int(EDQUOT)].contains(underlying.code) {
            return .insufficientSpace
        }
        return fallback
    }
}

final class BlogHomeWriter {
    private let url: URL
    private let workspace: BlogWorkspace
    private let handle: FileHandle
    private var byteCount = 0

    init(url: URL, workspace: BlogWorkspace) throws {
        self.url = url
        self.workspace = workspace
        handle = try FileHandle(forWritingTo: url)
    }

    func append(_ html: String) throws {
        try Task.checkCancellation()
        let data = Data(html.utf8)
        try BlogWorkspace.checkSpace(at: workspace.directory, writing: data.count, reserve: workspace.diskReserveBytes)
        do { try handle.write(contentsOf: data) }
        catch { throw BlogWorkspace.writeError(error, fallback: .workspaceFailed) }
        byteCount += data.count
    }

    func finish() throws -> BlogFile {
        do { try handle.close() }
        catch { throw BlogWorkspace.writeError(error, fallback: .workspaceFailed) }
        return BlogFile(format: .html, byteCount: byteCount, url: url, workspace: workspace)
    }
}
