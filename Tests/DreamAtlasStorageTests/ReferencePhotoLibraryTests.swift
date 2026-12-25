import DreamAtlasCore
import DreamAtlasStorage
import Foundation
import Testing

@MainActor @Test func referenceLibrarySurvivesReopeningAndRejectsStaleEdits() throws {
    let area = try storageFixtureDirectory()
    defer { try? FileManager.default.removeItem(at: area) }
    let image = try referenceLibraryPixel(limits: .defaults)
    let library = referenceLibrary(at: area)
    #expect(try library.entries().isEmpty)
    let photo = try library.save(name: "  Toy house ", comment: " Front view ", image: image, replacing: nil)

    let reopened = referenceLibrary(at: area)
    let entry = try #require(reopened.entries().first)
    #expect(entry.photo == photo)
    #expect(photo.name == "Toy house")
    #expect(photo.comment == "Front view")
    let updated = try reopened.save(name: "Toy cottage", comment: "Side view", image: nil, replacing: photo)
    #expect(updated.data == photo.data)
    #expect(updated.id == photo.id)
    #expect(updated.comment == "Side view")
    #expect(updated != photo)
    #expect(throws: ReferencePhotoLibraryError.changed) { try library.remove(entry) }

    let replacement = try referenceLibraryPixel(limits: .defaults, variant: true)
    let replaced = try reopened.save(name: updated.name, comment: updated.comment, image: replacement, replacing: updated)
    #expect(replaced.id == photo.id)
    #expect(replaced.data == replacement.data)
    #expect(replaced.data != image.data)
    #expect(try referenceLibrary(at: area).photo(id: photo.id) == replaced)
    let latest = try #require(reopened.entries().first)
    try reopened.remove(latest)
    #expect(try referenceLibrary(at: area).entries().isEmpty)
}

@MainActor @Test func handlesCorruptFilesAndDoesNotFollowReferencePhotoLinks() throws {
    let area = try storageFixtureDirectory()
    defer { try? FileManager.default.removeItem(at: area) }
    let library = referenceLibrary(at: area)
    let image = try referenceLibraryPixel(limits: .defaults)
    let valid = try library.save(name: "Toy tree", comment: "", image: image, replacing: nil)
    let directory = area.appendingPathComponent("reference-photos", isDirectory: true)
    let record = directory.appendingPathComponent(valid.id.uuidString + ".plist")
    let attributes = try FileManager.default.attributesOfItem(atPath: record.path)
    #expect(attributes[.posixPermissions] as? Int == 0o600)
    let directoryAttributes = try FileManager.default.attributesOfItem(atPath: directory.path)
    #expect(directoryAttributes[.posixPermissions] as? Int == 0o700)

    let corrupt = try library.save(name: "Toy car", comment: "Corrupt record", image: image, replacing: nil)
    try Data("invalid plist".utf8).write(to: directory.appendingPathComponent(corrupt.id.uuidString + ".plist"))
    let linkID = UUID()
    try FileManager.default.createSymbolicLink(at: directory.appendingPathComponent(linkID.uuidString + ".plist"),
                                               withDestinationURL: record)
    let inventory = try library.entries()
    #expect(inventory.compactMap(\.photo) == [valid])
    #expect(Set(inventory.filter { $0.photo == nil }.map(\.id)) == [corrupt.id, linkID])
    #expect(throws: ReferencePhotoLibraryError.damaged) { try library.photo(id: linkID) }
    try library.remove(try #require(inventory.first { $0.id == linkID }))
    #expect(try library.photo(id: valid.id) == valid)
    try library.remove(try #require(inventory.first { $0.id == corrupt.id }))
    #expect(try library.entries().compactMap(\.photo) == [valid])
}

@MainActor @Test func validatesReferencePhotoNamesCommentsAndCapacity() throws {
    let area = try storageFixtureDirectory()
    defer { try? FileManager.default.removeItem(at: area) }
    let limits = try JSONDecoder().decode(ReferencePhotoLimits.self, from: Data(#"{"count":1,"bytes":4096,"nameCharacters":12}"#.utf8))
    let library = ReferencePhotoLibrary(journalDirectory: area, limits: limits, images: .defaults, request: .defaults)
    let image = try referenceLibraryPixel(limits: .defaults)
    #expect(throws: ReferencePhotoLibraryError.name) {
        try library.save(name: " \n ", comment: "", image: image, replacing: nil)
    }
    #expect(throws: ReferencePhotoLibraryError.comment) {
        try library.save(name: "House", comment: String(repeating: "à", count: 513), image: image, replacing: nil)
    }
    let photo = try library.save(name: "House", comment: "", image: image, replacing: nil)
    #expect(throws: ReferencePhotoLibraryError.capacity) {
        try library.save(name: "Tree", comment: "", image: image, replacing: nil)
    }
    #expect(try library.entries().compactMap(\.photo) == [photo])
}

private func storageFixtureDirectory() throws -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false)
    return url
}

@MainActor private func referenceLibrary(at directory: URL) -> ReferencePhotoLibrary {
    ReferencePhotoLibrary(journalDirectory: directory, limits: .defaults, images: .defaults, request: .defaults)
}

private func referenceLibraryPixel(limits: ImageLimits, variant: Bool = false) throws -> DreamImage {
    let plain = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNwaPgPAALDAcBv0mA2AAAAAElFTkSuQmCC"
    let different = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGMQX/4UAAJ8AaQypWD4AAAAAElFTkSuQmCC"
    return try DreamImageImporter.convert(try #require(Data(base64Encoded: variant ? different : plain)), limits: limits)
}
