import DreamAtlasCore
import Foundation
import SwiftData

@MainActor
public final class SwiftDataDreamStore: DreamStore {
    private typealias Record = JournalSchemaV1.Record
    private let archive: JournalArchive
    private let context: ModelContext
    private let limits: JournalLimits

    public init(applicationSupport: URL, limits: JournalLimits) throws {
        archive = try JournalArchive(applicationSupport: applicationSupport)
        let schema = Schema(versionedSchema: JournalSchemaV1.self)
        let configuration = ModelConfiguration(schema: schema, url: archive.database, cloudKitDatabase: .none)
        do {
            let container = try ModelContainer(for: schema, configurations: [configuration])
            context = ModelContext(container)
            context.autosaveEnabled = false
        } catch {
            throw JournalError.archiveUnavailable
        }
        self.limits = limits
    }

    public func entries() throws -> [DreamEntry] {
        do {
            return try context.fetch(FetchDescriptor<Record>()).map(\.entry)
        } catch {
            throw JournalError.archiveUnavailable
        }
    }

    public func save(_ draft: DreamDraft, replacing entry: DreamEntry?) throws -> DreamEntry {
        let dream = try draft.validated(limits: limits)
        do {
            let record: Record
            if let entry {
                record = try currentRecord(for: entry)
                record.update(from: dream)
            } else {
                record = Record(dream: dream)
                context.insert(record)
            }
            try context.save()
            return record.entry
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
        let id = entry.id
        var request = FetchDescriptor<Record>(predicate: #Predicate { $0.id == id })
        request.fetchLimit = 1
        guard let record = try context.fetch(request).first, record.revision == entry.revision else {
            throw JournalError.entryChanged
        }
        return record
    }
}
