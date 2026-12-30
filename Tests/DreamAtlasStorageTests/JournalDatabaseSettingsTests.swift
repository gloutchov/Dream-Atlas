import DreamAtlasCore
@testable import DreamAtlasStorage
import Foundation
import Testing

@MainActor @Test func backsUpTheLiveDatabaseWithAttachmentsAndInterpretations() async throws {
    try await withJournalFolders { support, destination in
        let settings = JournalDatabaseSettings()
        let store = try await settings.open(applicationSupport: support, limits: .defaults)
        let png = try #require(Data(base64Encoded:
            "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jf2sAAAAASUVORK5CYII="))
        let image = DreamImage(data: png, caption: "Una luna sintetica")
        let content = try #require(InterpretationContent(text: "Un’interpretazione inventata", tags: ["luna"]))
        let entry = try store.save(DreamDraft(title: "Città di carta", body: "Un diario sintetico.", images: [image]), replacing: nil)
        let interpretation = try store.saveInterpretation(content, for: entry)

        try await settings.backup(to: destination)
        let first = try #require(settings.lastBackup)
        let contents = try FileManager.default.contentsOfDirectory(atPath: first.path)
        #expect(contents == ["journal.store"])
        #expect(try permissions(first) == 0o700)
        #expect(try permissions(first.appendingPathComponent("journal.store")) == 0o600)

        let later = try store.save(DreamDraft(title: "Salvato dopo il backup"), replacing: nil)
        try await settings.backup(to: destination)
        let second = try #require(settings.lastBackup)
        #expect(first != second)

        let firstCopy = try openCopy(first)
        #expect(try firstCopy.entry(id: entry.id) == entry)
        #expect(try firstCopy.interpretations() == [interpretation])
        #expect(throws: JournalError.openFailed) { try firstCopy.entry(id: later.id) }
        #expect(try openCopy(second).entry(id: later.id) == later)
        #expect(try store.entry(id: later.id) == later)
    }
}

@MainActor @Test func changesTheDatabaseOnTheNextLaunchAndKeepsExistingFolders() async throws {
    try await withJournalFolders { support, destination in
        let occupied = try makeFolder("Dream Atlas", in: destination)
        let sentinel = occupied.appendingPathComponent("existing.txt")
        try Data("existing".utf8).write(to: sentinel)

        let original: DreamEntry
        let auxiliary: URL
        do {
            let settings = JournalDatabaseSettings()
            let store = try await settings.open(applicationSupport: support, limits: .defaults)
            auxiliary = store.publicationHistoryFile
            try settings.choose(destination)
            #expect(settings.pendingPath == destination.path)
            #expect(settings.databaseURL == store.databaseURL)
            #expect(!FileManager.default.fileExists(atPath: destination.appendingPathComponent("Dream Atlas 2").path))
            original = try store.save(DreamDraft(title: "Ultimo sogno prima del riavvio"), replacing: nil)
        }

        let later: DreamEntry
        do {
            let settings = JournalDatabaseSettings()
            let store = try await settings.open(applicationSupport: support, limits: .defaults)
            #expect(settings.pendingPath == nil)
            #expect(!settings.relocationFailed)
            let selected = store.databaseURL.deletingLastPathComponent()
            #expect(selected.lastPathComponent == "Dream Atlas 2")
            #expect(selected.resolvingSymlinksInPath().deletingLastPathComponent() == destination.resolvingSymlinksInPath())
            #expect(store.publicationHistoryFile == auxiliary)
            #expect(try store.entry(id: original.id) == original)
            #expect(throws: JournalError.archiveInUse) { try JournalArchive(directory: selected) }
            later = try store.save(DreamDraft(title: "Nuovo sogno nel database scelto"), replacing: nil)
        }
        do {
            let current = try await JournalDatabaseSettings().open(applicationSupport: support, limits: .defaults)
            #expect(try current.entry(id: later.id) == later)
        }
        let source = try SwiftDataDreamStore(applicationSupport: support, limits: .defaults)
        #expect(try source.entry(id: original.id) == original)
        #expect(throws: JournalError.openFailed) { try source.entry(id: later.id) }
        #expect(try Data(contentsOf: sentinel) == Data("existing".utf8))
    }
}

@MainActor @Test func keepsUsingTheOriginalWhenThePendingFolderDisappearsAndCanCancelTheChange() async throws {
    try await withJournalFolders { support, destination in
        let saved: DreamEntry
        do {
            let settings = JournalDatabaseSettings()
            let store = try await settings.open(applicationSupport: support, limits: .defaults)
            saved = try store.save(DreamDraft(title: "Il diario resta qui"), replacing: nil)
            try settings.choose(destination)
        }

        try FileManager.default.removeItem(at: destination)
        do {
            let settings = JournalDatabaseSettings()
            let current = try await settings.open(applicationSupport: support, limits: .defaults)
            #expect(settings.relocationFailed)
            #expect(settings.pendingPath == destination.path)
            #expect(try current.entry(id: saved.id) == saved)
            try settings.cancelPending()
            #expect(settings.pendingPath == nil)
        }
        let settings = JournalDatabaseSettings()
        let current = try await settings.open(applicationSupport: support, limits: .defaults)
        #expect(!settings.relocationFailed)
        #expect(try current.entry(id: saved.id) == saved)
    }
}

@MainActor @Test func refusesToOpenAnEmptyReplacementWhenTheConfiguredDatabaseIsMissing() async throws {
    try await withJournalFolders { support, destination in
        do {
            let settings = JournalDatabaseSettings()
            let source = try await settings.open(applicationSupport: support, limits: .defaults)
            _ = try source.save(DreamDraft(title: "Sogno originale"), replacing: nil)
            try settings.choose(destination)
        }
        let database: URL
        do {
            let store = try await JournalDatabaseSettings().open(applicationSupport: support, limits: .defaults)
            database = store.databaseURL
            #expect(database.deletingLastPathComponent().resolvingSymlinksInPath().deletingLastPathComponent()
                    == destination.resolvingSymlinksInPath())
        }

        try FileManager.default.moveItem(at: database, to: database.appendingPathExtension("disconnected"))
        await #expect(throws: JournalError.archiveUnavailable) {
            try await JournalDatabaseSettings().open(applicationSupport: support, limits: .defaults)
        }
        #expect(!FileManager.default.fileExists(atPath: database.path))
    }
}

@MainActor @Test func rejectsSymbolicDatabaseLocationSettings() async throws {
    try await withJournalFolders { support, destination in
        let home = try makeFolder("Dream Atlas", in: support)
        let outside = destination.appendingPathComponent("other-settings")
        let contents = Data("untouched".utf8)
        try contents.write(to: outside)
        try FileManager.default.createSymbolicLink(at: home.appendingPathComponent("database-location.plist"),
                                                   withDestinationURL: outside)
        await #expect(throws: JournalDatabaseSettingsError.unavailable) {
            try await JournalDatabaseSettings().open(applicationSupport: support, limits: .defaults)
        }
        #expect(try Data(contentsOf: outside) == contents)
    }
}

@MainActor
private func openCopy(_ directory: URL) throws -> SwiftDataDreamStore {
    let archive = try JournalArchive(directory: directory)
    return try SwiftDataDreamStore(homeArchive: archive, archive: archive, folderAccess: nil, limits: .defaults)
}

private func permissions(_ url: URL) throws -> Int? {
    try (FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions] as? NSNumber)?.intValue
}

private func makeFolder(_ name: String, in parent: URL) throws -> URL {
    let folder = parent.appendingPathComponent(name, isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false,
                                            attributes: [.posixPermissions: 0o700])
    return folder
}

@MainActor
private func withJournalFolders(_ work: (URL, URL) async throws -> Void) async throws {
    let root = try makeFolder(UUID().uuidString, in: FileManager.default.temporaryDirectory)
    defer { try? FileManager.default.removeItem(at: root) }
    try await work(makeFolder("Application Support", in: root), makeFolder("Selected Folder", in: root))
}
