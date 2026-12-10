import DreamAtlasCore
import DreamAtlasWebP
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct BlogImageEncoder {
    struct Encoded {
        let data: Data
        let format: BlogFile.Format
        let width: Int
        let height: Int
    }

    private let source: CGImageSource
    private let fallbackType: CFString
    private let fallbackFormat: BlogFile.Format
    private let webpQuality: Float
    private let jpegQuality: Double

    init(data: Data, limits: BlogLimits) throws {
        (source, fallbackType) = try DreamImageImporter.validatedSource(data, limits: DreamImageImporter.derivativeLimits)
        fallbackFormat = fallbackType as String == UTType.jpeg.identifier ? .jpg : .png
        webpQuality = Float(limits.webpQuality)
        jpegQuality = limits.jpegQuality
    }

    func encode(longestEdge: Int) throws -> Encoded {
        try Task.checkCancellation()
        let thumbnail = try DreamImageImporter.thumbnail(source, longestEdge: longestEdge)
        let width = thumbnail.width
        let height = thumbnail.height
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let bitmap = CGContext(data: nil, width: width, height: height,
                                     bitsPerComponent: 8, bytesPerRow: 0, space: colorSpace,
                                     bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                                         | CGBitmapInfo.byteOrder32Big.rawValue),
              let bytes = bitmap.data else { throw BlogError.invalidImage }
        bitmap.draw(thumbnail, in: CGRect(x: 0, y: 0, width: width, height: height))

        // Export both candidates from normalized pixels. Encode the fallback before
        // libwebp converts the bitmap's premultiplied channels in place.
        let fallback = nativeEncode(bitmap)
        try Task.checkCancellation()
        var output: UnsafeMutablePointer<UInt8>?
        let size = DAWebPEncode(bytes.assumingMemoryBound(to: UInt8.self), Int32(width), Int32(height),
                                Int32(bitmap.bytesPerRow), webpQuality, &output)
        if let output, size > 0 {
            let webp = Data(bytesNoCopy: output, count: size, deallocator: .custom { pointer, _ in DAWebPFree(pointer) })
            if size < (fallback?.count ?? Int.max) {
                return Encoded(data: webp, format: .webp, width: width, height: height)
            }
        }
        guard let fallback else { throw BlogError.invalidImage }
        return Encoded(data: fallback, format: fallbackFormat, width: width, height: height)
    }

    private func nativeEncode(_ bitmap: CGContext) -> Data? {
        let output = NSMutableData()
        guard let pixels = bitmap.makeImage(),
              let destination = CGImageDestinationCreateWithData(output, fallbackType, 1, nil) else { return nil }
        let options = [kCGImageDestinationLossyCompressionQuality: jpegQuality] as CFDictionary
        CGImageDestinationAddImage(destination, pixels, options)
        return CGImageDestinationFinalize(destination) ? output as Data : nil
    }
}
