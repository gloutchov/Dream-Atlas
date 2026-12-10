@testable import DreamAtlas
import Darwin
import DreamAtlasCore
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

@MainActor
@Test(.enabled(if: ProcessInfo.processInfo.environment["DREAM_ATLAS_LARGE_EDITION_STORIES"] != nil))
func measuresLargeBlogEditionUsingOneSavedStoryAtATime() async throws {
    let count = try #require(Int(ProcessInfo.processInfo.environment["DREAM_ATLAS_LARGE_EDITION_STORIES"] ?? ""))
    let manager = FileManager.default
    let directory = manager.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    try manager.createDirectory(at: directory, withIntermediateDirectories: false)
    defer { try? manager.removeItem(at: directory) }

    let image = directory.appendingPathComponent("noise.png")
    try writeNoise(to: image)
    let inputBytes = try #require(image.resourceValues(forKeys: [.fileSizeKey]).fileSize) * count
    let limits = try JSONDecoder().decode(JournalLimits.self, from: Data(
        #"{"titleCharacters":160,"bodyBytes":262144,"blog":{"webpQuality":100}}"#.utf8
    ))
    let store = LargeBlogStore(count: count, image: image)
    let journal = try JournalSession(store: store, limits: limits)
    let composer = BlogComposer(journal: journal)
    for entry in journal.entries { composer.select(true, dreamID: entry.id) }
    let baseline = peakResidentBytes()
    composer.generate(title: "Synthetic edition", language: .english)

    let deadline = ContinuousClock.now + .seconds(600)
    while composer.busy != nil && ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(50))
    }
    let site = try #require(composer.site)
    #expect(site.postTitles.count == count && store.entryReads == count)
    if count > 50 {
        #expect(inputBytes > 96 * 1024 * 1024)
        #expect(site.byteCount > 96 * 1024 * 1024)
    }
    print("M12 capacity: \(count) stories, \(inputBytes) input bytes, \(site.byteCount) output bytes, "
        + "\(baseline) baseline peak RSS bytes, \(peakResidentBytes()) peak RSS bytes")
}

private func peakResidentBytes() -> Int {
    var usage = rusage()
    precondition(getrusage(RUSAGE_SELF, &usage) == 0)
    return usage.ru_maxrss
}

private func writeNoise(to url: URL) throws {
    let width = 1600
    let height = 1200
    let context = try #require(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                         bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                         bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
                                             | CGBitmapInfo.byteOrder32Big.rawValue))
    let pixels = try #require(context.data).assumingMemoryBound(to: UInt8.self)
    var state: UInt32 = 123456789
    for i in stride(from: 0, to: width * height * 4, by: 4) {
        state = state &* 1664525 &+ 1013904223
        pixels[i] = UInt8(truncatingIfNeeded: state >> 24)
        pixels[i + 1] = UInt8(truncatingIfNeeded: state >> 16)
        pixels[i + 2] = UInt8(truncatingIfNeeded: state >> 8)
        pixels[i + 3] = 255
    }
    let destination = try #require(CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil))
    CGImageDestinationAddImage(destination, try #require(context.makeImage()), nil)
    try #require(CGImageDestinationFinalize(destination))
}

private final class LargeBlogStore: DreamStore {
    private let cachedSummaries: [DreamSummary]
    private let image: URL
    private(set) var entryReads = 0

    init(count: Int, image: URL) {
        cachedSummaries = (1...count).map { number in
            DreamEntry(id: UUID(), dream: DreamDraft(title: "Synthetic story \(number)"), revision: 1).summary
        }
        self.image = image
    }

    func summaries() throws -> [DreamSummary] { cachedSummaries }

    func entry(id: UUID) throws -> DreamEntry {
        guard let summary = cachedSummaries.first(where: { $0.id == id }) else { throw JournalError.openFailed }
        entryReads += 1
        let photo = DreamImage(data: try Data(contentsOf: image), caption: "Synthetic pixels")
        return DreamEntry(id: id, dream: DreamDraft(title: summary.title, images: [photo]), revision: 1)
    }

    func save(_ draft: DreamDraft, replacing entry: DreamEntry?) throws -> DreamEntry { throw JournalError.saveFailed }
    func delete(_ entry: DreamEntry) throws { throw JournalError.deleteFailed }
}
