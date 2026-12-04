import DreamAtlasCore
import DreamAtlasStorage
import Foundation
import Testing

@MainActor @Test func createsChangesReopensAndDeletesAStoredDream() throws {
    try withTemporaryDirectory { directory in
        let dream = DreamDraft(title: "La luna di carta", body: "Racconto inventato.\n\n")
        let changed = DreamDraft(title: "La città di carta", date: dream.date, body: dream.body)
        let saved: DreamEntry
        do {
            let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
            #expect(try store.entries().isEmpty)
            let original = try store.save(dream, replacing: nil)
            saved = try store.save(changed, replacing: original)
            #expect(saved.id == original.id)
            #expect(saved.revision == original.revision + 1)
            #expect(throws: JournalError.entryChanged) { try store.save(dream, replacing: original) }
            #expect(throws: JournalError.entryChanged) { try store.delete(original) }
        }
        do {
            let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
            #expect(try store.entries() == [saved])
            #expect(saved.dream == changed)
            try store.delete(saved)
        }
        let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
        #expect(try store.entries().isEmpty)
    }
}

@MainActor @Test func rejectsSecondWriterAndUsesPrivateArchivePermissions() throws {
    try withTemporaryDirectory { directory in
        let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
        #expect(throws: JournalError.archiveInUse) {
            try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
        }
        let archive = directory.appendingPathComponent("Dream Atlas")
        let attributes = try FileManager.default.attributesOfItem(atPath: archive.path)
        #expect((attributes[.posixPermissions] as? NSNumber)?.intValue == 0o700)
        #expect(try store.entries().isEmpty)
    }
}

@MainActor @Test func rejectsSymbolicDatabaseAndSidecarPaths() throws {
    for suffix in ["", "-wal", "-shm"] {
        try withTemporaryDirectory { directory in
            let archive = directory.appendingPathComponent("Dream Atlas")
            try FileManager.default.createDirectory(at: archive, withIntermediateDirectories: false,
                                                    attributes: [.posixPermissions: 0o700])
            let outside = directory.appendingPathComponent("outside")
            let contents = Data("untouched".utf8)
            try contents.write(to: outside)
            let link = archive.appendingPathComponent("journal.store" + suffix)
            try FileManager.default.createSymbolicLink(at: link, withDestinationURL: outside)
            #expect(throws: JournalError.archiveUnavailable) {
                try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
            }
            #expect(try Data(contentsOf: outside) == contents)
        }
    }
}

@MainActor @Test func rejectsInvalidEditWithoutLosingStoredEntry() throws {
    try withTemporaryDirectory { directory in
        let store = try SwiftDataDreamStore(applicationSupport: directory, limits: .defaults)
        let saved = try store.save(DreamDraft(title: "Un’isola"), replacing: nil)
        #expect(throws: JournalError.emptyTitle) { try store.save(DreamDraft(), replacing: saved) }
        #expect(try store.entries() == [saved])
    }
}

private func withTemporaryDirectory(_ body: (URL) throws -> Void) throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: directory) }
    try body(directory)
}
