import Darwin
import Foundation
import ImageIO
import UniformTypeIdentifiers

public struct DreamImage: Equatable, Identifiable, Sendable {
    public let id: UUID
    public let data: Data
    public var caption: String

    package init(id: UUID = UUID(), data: Data, caption: String = "") {
        self.id = id
        self.data = data
        self.caption = caption
    }

    package func validate(limits: ImageLimits) throws {
        guard caption.unicodeScalars.count <= limits.captionCharacters else { throw JournalError.captionTooLong }
        guard data.count <= limits.bytes else { throw JournalError.imageTooLarge }
    }
}

public enum DreamImageImporter {
    package static let derivativeLimits = ImageLimits(count: 12, bytes: 10 * 1024 * 1024, pixels: 32_000_000,
                                                      longestEdge: 1600, captionCharacters: 1024, jpegQuality: 0.9)

    package static func publicDerivative(of data: Data) throws -> Data {
        try convert(data, limits: derivativeLimits).data
    }

    public static func load(from url: URL, limits: ImageLimits) throws -> DreamImage {
        guard url.isFileURL else { throw JournalError.imageUnreadable }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }

        let descriptor = url.withUnsafeFileSystemRepresentation { path in
            path.map { Darwin.open($0, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK) } ?? -1
        }
        guard descriptor >= 0 else { throw JournalError.imageUnreadable }
        let file = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        defer { try? file.close() }
        var attributes = stat()
        guard fstat(descriptor, &attributes) == 0, (attributes.st_mode & S_IFMT) == S_IFREG else {
            throw JournalError.imageUnreadable
        }
        guard attributes.st_size <= limits.bytes else { throw JournalError.imageTooLarge }
        let data: Data
        do {
            data = try file.read(upToCount: limits.bytes + 1) ?? Data()
        } catch {
            throw JournalError.imageUnreadable
        }
        try Task.checkCancellation()
        return try convert(data, limits: limits)
    }

    package static func convert(_ data: Data, limits: ImageLimits) throws -> DreamImage {
        let (source, type) = try validatedSource(data, limits: limits)
        let thumbnail = try thumbnail(source, longestEdge: limits.longestEdge)
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)
        guard let colorSpace, let bitmap = CGContext(data: nil, width: thumbnail.width, height: thumbnail.height,
                                   bitsPerComponent: 8, bytesPerRow: 0, space: colorSpace,
                                   bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            throw JournalError.invalidImage
        }
        bitmap.draw(thumbnail, in: CGRect(x: 0, y: 0, width: thumbnail.width, height: thumbnail.height))
        let output = NSMutableData()
        guard let pixels = bitmap.makeImage(),
              let encoder = CGImageDestinationCreateWithData(output, type, 1, nil) else {
            throw JournalError.invalidImage
        }
        let options = [kCGImageDestinationLossyCompressionQuality: limits.jpegQuality] as CFDictionary
        CGImageDestinationAddImage(encoder, pixels, options)
        guard CGImageDestinationFinalize(encoder) else { throw JournalError.invalidImage }
        let image = DreamImage(data: output as Data)
        try image.validate(limits: limits)
        return image
    }

    package static func validatedSource(_ data: Data, limits: ImageLimits) throws -> (CGImageSource, CFString) {
        guard data.count <= limits.bytes else { throw JournalError.imageTooLarge }
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions),
              let type = CGImageSourceGetType(source),
              type as String == UTType.jpeg.identifier || type as String == UTType.png.identifier,
              CGImageSourceGetCount(source) == 1,
              CGImageSourceGetStatus(source) == .statusComplete,
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int,
              width > 0, height > 0 else { throw JournalError.invalidImage }
        guard width <= limits.pixels / height else { throw JournalError.imageTooLarge }
        return (source, type)
    }

    package static func thumbnail(_ source: CGImageSource, longestEdge: Int) throws -> CGImage {
        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: longestEdge,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions as CFDictionary),
              CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete else {
            throw JournalError.invalidImage
        }
        return thumbnail
    }
}
