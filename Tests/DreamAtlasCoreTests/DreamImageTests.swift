@testable import DreamAtlasCore
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

@Test(arguments: [UTType.jpeg, .png])
func importsStaticImagesAndRebuildsPixelsWithoutOriginalMetadata(type: UTType) throws {
    let original = try imageFixture(type: type)
    let limits = ImageLimits(count: 2, bytes: 32_000, pixels: 500, longestEdge: 10,
                             captionCharacters: 40, jpegQuality: 0.9)
    let imported = try DreamImageImporter.convert(original, limits: limits)
    let source = try #require(CGImageSourceCreateWithData(imported.data as CFData, nil))
    let properties = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    #expect(CGImageSourceGetType(source) as String? == type.identifier)
    #expect(image.width == 10)
    #expect(image.height == 5)
    #expect(properties[kCGImagePropertyGPSDictionary] == nil)
    #expect(imported.data.range(of: Data("synthetic image comment".utf8)) == nil)
}

@Test func rejectsCorruptUnsupportedAndOversizedImages() throws {
    let valid = try imageFixture(type: .png)
    #expect(throws: JournalError.invalidImage) {
        try DreamImageImporter.convert(Data("not an image".utf8), limits: .defaults)
    }
    #expect(throws: JournalError.invalidImage) {
        try DreamImageImporter.convert(Data(valid.prefix(valid.count / 2)), limits: .defaults)
    }
    #expect(throws: JournalError.invalidImage) {
        try DreamImageImporter.convert(imageFixture(type: .tiff), limits: .defaults)
    }
    let tinyBytes = ImageLimits(count: 1, bytes: 8, pixels: 500, longestEdge: 20,
                                captionCharacters: 40, jpegQuality: 0.9)
    #expect(throws: JournalError.imageTooLarge) { try DreamImageImporter.convert(valid, limits: tinyBytes) }
    let tinyPixels = ImageLimits(count: 1, bytes: 32_000, pixels: 199, longestEdge: 20,
                                 captionCharacters: 40, jpegQuality: 0.9)
    #expect(throws: JournalError.imageTooLarge) { try DreamImageImporter.convert(valid, limits: tinyPixels) }
}

@Test func readsOnlyTheSelectedRegularFileAndValidatesImageEdits() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: directory) }
    let file = directory.appendingPathComponent("fixture.png")
    let link = directory.appendingPathComponent("link.png")
    try imageFixture(type: .png).write(to: file)
    try FileManager.default.createSymbolicLink(at: link, withDestinationURL: file)
    var imported = try DreamImageImporter.load(from: file, limits: .defaults)
    #expect(throws: JournalError.imageUnreadable) { try DreamImageImporter.load(from: link, limits: .defaults) }
    #expect(throws: JournalError.imageUnreadable) { try DreamImageImporter.load(from: directory, limits: .defaults) }
    #expect(throws: JournalError.invalidImage) {
        try DreamDraft(title: "Sogno", images: [imported, imported]).validated(limits: .defaults)
    }
    imported.caption = String(repeating: "a", count: ImageLimits.defaults.captionCharacters + 1)
    #expect(throws: JournalError.captionTooLong) {
        try DreamDraft(title: "Sogno", images: [imported]).validated(limits: .defaults)
    }
    let tooMany = (0...ImageLimits.defaults.count).map { _ in DreamImage(data: imported.data) }
    #expect(throws: JournalError.tooManyImages) {
        try DreamDraft(title: "Sogno", images: tooMany).validated(limits: .defaults)
    }
}

private func imageFixture(type: UTType) throws -> Data {
    let context = try #require(CGContext(data: nil, width: 20, height: 10, bitsPerComponent: 8, bytesPerRow: 0,
                                        space: CGColorSpaceCreateDeviceRGB(),
                                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
    context.setFillColor(red: 0.1, green: 0.2, blue: 0.5, alpha: 1)
    context.fill(CGRect(x: 0, y: 0, width: 20, height: 10))
    let image = try #require(context.makeImage())
    let data = NSMutableData()
    let destination = try #require(CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil))
    let properties: [CFString: Any] = [
        kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 32, kCGImagePropertyGPSLongitude: 42],
        kCGImagePropertyPNGDictionary: [kCGImagePropertyPNGComment: "synthetic image comment"]
    ]
    CGImageDestinationAddImage(destination, image, properties as CFDictionary)
    try #require(CGImageDestinationFinalize(destination))
    return data as Data
}
