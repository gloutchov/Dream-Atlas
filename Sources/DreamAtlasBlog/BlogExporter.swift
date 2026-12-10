import Darwin
import Foundation

package enum BlogExporter {
    package static func write(_ site: BlogSite, inside parent: URL) throws -> URL {
        guard parent.isFileURL,
              BlogPath.components(of: site.folderName) == [site.folderName] else { throw BlogError.invalidPath }
        let accessed = parent.startAccessingSecurityScopedResource()
        defer { if accessed { parent.stopAccessingSecurityScopedResource() } }

        let manager = FileManager.default
        let stage = parent.appendingPathComponent(".dream-atlas-\(UUID().uuidString)", isDirectory: true)
        do {
            try manager.createDirectory(at: stage, withIntermediateDirectories: false,
                                        attributes: [.posixPermissions: 0o700])
        } catch { throw BlogError.exportFailed }
        var installed = false
        defer { if !installed { try? manager.removeItem(at: stage) } }

        do {
            try BlogWorkspace.checkSpace(at: parent, writing: site.byteCount, reserve: site.diskReserveBytes)
            for (path, file) in site.files {
                try Task.checkCancellation()
                guard let parts = BlogPath.components(of: path) else { throw BlogError.invalidPath }
                let fileURL = parts.reduce(stage) { $0.appendingPathComponent($1) }
                try manager.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
                try manager.copyItem(at: file.url, to: fileURL)
            }
            for number in 1...1000 {
                try Task.checkCancellation()
                let name = number == 1 ? site.folderName : "\(site.folderName)-\(number)"
                let destination = parent.appendingPathComponent(name, isDirectory: true)
                let errorCode = stage.withUnsafeFileSystemRepresentation { source in
                    destination.withUnsafeFileSystemRepresentation { target in
                        renamex_np(source, target, UInt32(RENAME_EXCL)) == 0 ? 0 : errno
                    }
                }
                if errorCode == 0 {
                    installed = true
                    return destination
                }
                if errorCode != EEXIST { throw BlogError.exportFailed }
            }
        } catch let error as BlogError { throw error }
        catch is CancellationError { throw CancellationError() }
        catch { throw BlogWorkspace.writeError(error, fallback: .exportFailed) }
        throw BlogError.exportFailed
    }
}
