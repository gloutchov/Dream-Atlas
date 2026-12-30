import DreamAtlasCore
import Foundation
import Observation
import Security

package enum JournalDatabaseSettingsError: Error, Equatable {
    case unavailable, invalidFolder, notLocal, copyFailed
}

@MainActor
@Observable
package final class JournalDatabaseSettings {
    package enum Operation { case relocating, backingUp }

    package private(set) var databaseURL: URL?
    package private(set) var operation: Operation?
    package private(set) var relocationFailed = false
    package private(set) var lastBackup: URL?

    private var locations = JournalDatabaseLocations()
    @ObservationIgnored private weak var store: SwiftDataDreamStore?
    @ObservationIgnored private var locationFile: JournalLocationFile?
    private let securityScoped: Bool

    package init() {
        let task = SecTaskCreateFromSelf(nil)
        securityScoped = task.flatMap { SecTaskCopyValueForEntitlement($0, "com.apple.security.app-sandbox" as CFString, nil) }
            as? Bool == true
    }

    package var pendingPath: String? { locations.pending?.path }

    package var databasePath: String? {
        databaseURL?.path ?? locations.active.map { "\($0.parent.path)/\($0.folderName)/\(JournalArchive.databaseName)" }
    }

    package func open(applicationSupport: URL, limits: JournalLimits) async throws -> SwiftDataDreamStore {
        databaseURL = nil
        let home = try JournalArchive(applicationSupport: applicationSupport)
        let file = JournalLocationFile(directory: home.directory)
        locations = try file.read()
        locationFile = file

        let existing: SwiftDataDreamStore
        if let location = locations.active {
            let (access, bookmark) = try location.parent.resolve()
            try access.validate(local: true)
            let directory = try location.directory(in: access.folder)
            let archive = try JournalArchive(directory: directory)
            existing = try SwiftDataDreamStore(homeArchive: home, archive: archive, folderAccess: access, limits: limits)
            if bookmark != location.parent {
                var refreshed = locations
                refreshed.active?.parent = bookmark
                if (try? file.write(refreshed)) != nil { locations = refreshed }
            }
        } else {
            existing = try SwiftDataDreamStore(homeArchive: home, archive: home, folderAccess: nil, limits: limits)
        }

        let opened: SwiftDataDreamStore
        if let pending = locations.pending {
            operation = .relocating
            defer { operation = nil }
            do {
                opened = try await relocate(existing, using: pending, home: home, file: file, limits: limits)
                relocationFailed = false
            } catch {
                relocationFailed = true
                opened = existing
            }
        } else {
            opened = existing
        }
        store = opened
        databaseURL = opened.databaseURL
        return opened
    }

    package func choose(_ folder: URL) throws {
        guard let store, let locationFile, operation == nil else { throw JournalDatabaseSettingsError.unavailable }
        let access = try JournalFolderAccess(folder)
        try access.validate(local: true)
        let current = store.databaseURL.deletingLastPathComponent().resolvingSymlinksInPath().path
        let destination = folder.resolvingSymlinksInPath().path
        guard destination != current, !destination.hasPrefix(current + "/") else {
            throw JournalDatabaseSettingsError.invalidFolder
        }
        var updated = locations
        updated.pending = try FolderBookmark(folder: folder, securityScoped: securityScoped)
        try locationFile.write(updated)
        locations = updated
        relocationFailed = false
    }

    package func cancelPending() throws {
        guard store != nil, let locationFile, operation == nil else { throw JournalDatabaseSettingsError.unavailable }
        var updated = locations
        updated.pending = nil
        try locationFile.write(updated)
        locations = updated
        relocationFailed = false
    }

    package func backup(to folder: URL) async throws {
        guard let store, operation == nil else { throw JournalDatabaseSettingsError.unavailable }
        let access = try JournalFolderAccess(folder)
        try access.validate(local: false)
        operation = .backingUp
        defer {
            operation = nil
            withExtendedLifetime(access) {}
            withExtendedLifetime(store) {}
        }
        lastBackup = nil
        lastBackup = try await Self.snapshot(from: store.databaseURL, in: folder, for: .backup)
    }

    private func relocate(_ existing: SwiftDataDreamStore, using pending: FolderBookmark, home: JournalArchive,
                          file: JournalLocationFile, limits: JournalLimits) async throws -> SwiftDataDreamStore {
        defer { withExtendedLifetime(existing) {} }
        let (access, bookmark) = try pending.resolve()
        try access.validate(local: true)
        let directory = try await Self.snapshot(from: existing.databaseURL, in: access.folder, for: .relocation)
        let archive = try JournalArchive(directory: directory)
        let copy = try SwiftDataDreamStore(homeArchive: home, archive: archive, folderAccess: access, limits: limits)
        let updated = JournalDatabaseLocations(active: .init(parent: bookmark, folderName: directory.lastPathComponent))
        try file.write(updated)
        locations = updated
        return copy
    }

    private static func snapshot(from source: URL, in parent: URL, for purpose: JournalDatabaseSnapshot.Purpose) async throws -> URL {
        try await Task.detached(priority: .userInitiated) {
            try JournalDatabaseSnapshot.create(from: source, in: parent, for: purpose)
        }.value
    }
}
