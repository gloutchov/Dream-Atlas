import Darwin
import DreamAtlasCore
import Foundation

package struct ReferencePhoto: Codable, Equatable, Identifiable, Sendable {
    package let id: UUID
    let revision: UUID
    package let name: String
    package let comment: String
    package let data: Data
}

package enum ReferencePhotoLibraryError: Error, Equatable {
    case unavailable, damaged, changed, name, comment, capacity
}

@MainActor
package final class ReferencePhotoLibrary {
    package struct Entry: Identifiable {
        package let id: UUID
        package let photo: ReferencePhoto?
    }

    private struct File {
        let id: UUID
        let url: URL
        let bytes: Int
    }

    private let directory: URL
    private let limits: ReferencePhotoLimits
    package let imageLimits: ImageLimits
    private let commentBytes: Int

    private var maxRecordBytes: Int {
        // Allow for UTF-8/UTF-16 text and the binary property list envelope.
        imageLimits.bytes + (commentBytes + limits.nameCharacters) * 4 + 4096
    }

    package init(journalDirectory: URL, limits: ReferencePhotoLimits, images: ImageLimits, request: OpenAIImageLimits) {
        directory = journalDirectory.appendingPathComponent("reference-photos", isDirectory: true)
        self.limits = limits
        imageLimits = ImageLimits(count: 1, bytes: min(images.bytes, request.referenceBytes), pixels: images.pixels,
                                  longestEdge: images.longestEdge, captionCharacters: images.captionCharacters,
                                  jpegQuality: images.jpegQuality)
        commentBytes = request.commentBytes
    }

    package func entries() throws -> [Entry] {
        let files = try files()
        var budget = limits.bytes
        return files.sorted { $0.id.uuidString < $1.id.uuidString }.map { file in
            guard file.bytes <= budget, let photo = try? read(file.url, id: file.id, maxBytes: budget) else {
                return Entry(id: file.id, photo: nil)
            }
            budget -= file.bytes
            return Entry(id: file.id, photo: photo)
        }
        .sorted { ($0.photo?.name ?? "").localizedStandardCompare($1.photo?.name ?? "") == .orderedAscending }
    }

    package func photo(id: UUID) throws -> ReferencePhoto {
        try prepareDirectory()
        return try read(url(for: id), id: id, maxBytes: limits.bytes)
    }

    @discardableResult
    package func save(name: String, comment: String, image: DreamImage?, replacing original: ReferencePhoto?) throws -> ReferencePhoto {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let comment = comment.trimmingCharacters(in: .whitespacesAndNewlines)
        try validate(name: name, comment: comment)
        if let original, (try? photo(id: original.id)) != original { throw ReferencePhotoLibraryError.changed }
        guard let data = image?.data ?? original?.data else { throw ReferencePhotoLibraryError.damaged }
        _ = try DreamImageImporter.validatedSource(data, limits: imageLimits)

        let photo = ReferencePhoto(id: original?.id ?? UUID(), revision: UUID(), name: name, comment: comment, data: data)
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        let encoded = try encoder.encode(photo)
        let others = try files().filter { $0.id != photo.id }
        let remaining = others.reduce(limits.bytes) { max(0, $0 - $1.bytes) }
        guard others.count < limits.count, encoded.count <= remaining else { throw ReferencePhotoLibraryError.capacity }
        try write(encoded, to: url(for: photo.id))
        return photo
    }

    package func remove(_ entry: Entry) throws {
        try prepareDirectory()
        guard (try? photo(id: entry.id)) == entry.photo else { throw ReferencePhotoLibraryError.changed }
        // Unlink only the UUID-named record. A corrupt symlink's target is never opened or removed.
        guard unlink(url(for: entry.id).path) == 0 else { throw ReferencePhotoLibraryError.unavailable }
    }

    private func validate(name: String, comment: String) throws {
        guard !name.isEmpty, name.unicodeScalars.count <= limits.nameCharacters,
              !name.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains) else {
            throw ReferencePhotoLibraryError.name
        }
        guard comment.utf8.count <= commentBytes else { throw ReferencePhotoLibraryError.comment }
    }

    private func prepareDirectory() throws {
        let path = directory.path
        guard mkdir(path, 0o700) == 0 || errno == EEXIST else { throw ReferencePhotoLibraryError.unavailable }
        var attributes = stat()
        guard lstat(path, &attributes) == 0, (attributes.st_mode & S_IFMT) == S_IFDIR,
              attributes.st_uid == geteuid(), (attributes.st_mode & 0o077) == 0 else {
            throw ReferencePhotoLibraryError.unavailable
        }
    }

    private func files() throws -> [File] {
        try prepareDirectory()
        return try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil).compactMap { url in
            guard url.pathExtension == "plist", let id = UUID(uuidString: url.deletingPathExtension().lastPathComponent),
                  url.lastPathComponent == self.url(for: id).lastPathComponent else { return nil }
            var attributes = stat()
            guard lstat(url.path, &attributes) == 0 else { throw ReferencePhotoLibraryError.unavailable }
            return File(id: id, url: url, bytes: Int(attributes.st_size))
        }
    }

    private func url(for id: UUID) -> URL {
        directory.appendingPathComponent(id.uuidString).appendingPathExtension("plist")
    }

    private func read(_ url: URL, id: UUID, maxBytes: Int) throws -> ReferencePhoto {
        let maxBytes = min(maxBytes, maxRecordBytes)
        let descriptor = open(url.path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK)
        guard descriptor >= 0 else { throw ReferencePhotoLibraryError.damaged }
        let file = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        defer { try? file.close() }
        var attributes = stat()
        guard fstat(descriptor, &attributes) == 0, (attributes.st_mode & S_IFMT) == S_IFREG,
              attributes.st_uid == geteuid(), attributes.st_nlink == 1, (attributes.st_mode & 0o077) == 0,
              attributes.st_size > 0, attributes.st_size <= maxBytes,
              let data = try? file.read(upToCount: maxBytes + 1), data.count == attributes.st_size,
              let photo = try? PropertyListDecoder().decode(ReferencePhoto.self, from: data), photo.id == id else {
            throw ReferencePhotoLibraryError.damaged
        }
        try validate(name: photo.name, comment: photo.comment)
        _ = try DreamImageImporter.validatedSource(photo.data, limits: imageLimits)
        return photo
    }

    private func write(_ data: Data, to destination: URL) throws {
        let staging = directory.appendingPathComponent(".\(UUID().uuidString).pending")
        let descriptor = open(staging.path, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard descriptor >= 0 else { throw ReferencePhotoLibraryError.unavailable }
        let file = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        defer { try? file.close(); _ = unlink(staging.path) }
        try file.write(contentsOf: data)
        try file.synchronize()
        try file.close()
        guard rename(staging.path, destination.path) == 0 else { throw ReferencePhotoLibraryError.unavailable }
    }
}
