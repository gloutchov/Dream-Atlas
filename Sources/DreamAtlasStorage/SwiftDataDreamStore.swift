import DreamAtlasCore
import Foundation
import SwiftData

@MainActor
public final class SwiftDataDreamStore: DreamStore {
    private typealias Record = JournalSchemaV3.Record
    private let archive: JournalArchive
    private let context: ModelContext
    private let limits: JournalLimits

    public init(applicationSupport: URL, limits: JournalLimits) throws {
        archive = try JournalArchive(applicationSupport: applicationSupport)
        let schema = Schema(versionedSchema: JournalSchemaV3.self)
        let configuration = ModelConfiguration(schema: schema, url: archive.database, cloudKitDatabase: .none)
        do {
            let container = try ModelContainer(for: schema, migrationPlan: JournalMigration.self, configurations: [configuration])
            context = ModelContext(container)
            context.autosaveEnabled = false
        } catch {
            throw JournalError.archiveUnavailable
        }
        self.limits = limits
    }

    package var publicationHistoryFile: URL {
        archive.database.deletingLastPathComponent().appendingPathComponent("blog-publications.json")
    }

    public func summaries() throws -> [DreamSummary] {
        do {
            return try context.fetch(FetchDescriptor<Record>()).map { try $0.summary() }
        } catch {
            throw JournalError.archiveUnavailable
        }
    }

    public func entry(id: UUID) throws -> DreamEntry {
        do {
            guard let record = try fetch(id: id) else { throw JournalError.openFailed }
            return try record.entry()
        } catch {
            throw JournalError.openFailed
        }
    }

    public func save(_ draft: DreamDraft, replacing entry: DreamEntry?) throws -> DreamEntry {
        let dream = try draft.validated(limits: limits)
        do {
            let record: Record
            if let entry {
                record = try currentRecord(for: entry)
                record.revision += 1
            } else {
                record = Record(dream: dream)
                context.insert(record)
            }
            try record.apply(dream, context: context, limits: limits.story)
            let saved = DreamEntry(id: record.id, dream: dream, revision: record.revision)
            try context.save()
            return saved
        } catch {
            context.rollback()
            throw (error as? JournalError) ?? .saveFailed
        }
    }

    public func delete(_ entry: DreamEntry) throws {
        do {
            context.delete(try currentRecord(for: entry))
            try context.save()
        } catch {
            context.rollback()
            throw (error as? JournalError) ?? .deleteFailed
        }
    }

    private func currentRecord(for entry: DreamEntry) throws -> Record {
        guard let record = try fetch(id: entry.id), record.revision == entry.revision else {
            throw JournalError.entryChanged
        }
        return record
    }

    private func fetch(id: UUID) throws -> Record? {
        var request = FetchDescriptor<Record>(predicate: #Predicate { $0.id == id })
        request.fetchLimit = 1
        return try context.fetch(request).first
    }
}
