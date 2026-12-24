import Darwin
import DreamAtlasCore
import Foundation

struct WikiEvent: Codable, Sendable {
    enum Kind: String, Codable, Sendable { case ingest, invalidate }
    let kind: Kind
    let date: Date
    let count: Int
}

package actor JournalWikiStore {
    private struct State: Codable, Sendable {
        let version: Int = 1
        var notes: [WikiNote] = []
        var events: [WikiEvent] = []

        enum CodingKeys: String, CodingKey { case version, notes, events }

        init() {}

        init(from decoder: any Decoder) throws {
            let fields = try decoder.container(keyedBy: CodingKeys.self)
            guard try fields.decode(Int.self, forKey: .version) == version else { throw WikiError.unavailable }
            notes = try fields.decode([WikiNote].self, forKey: .notes)
            events = try fields.decode([WikiEvent].self, forKey: .events)
        }
    }

    private let folder: URL
    private let limits: AssistantLimits
    private let manager = FileManager.default

    package init(folder: URL, limits: AssistantLimits) {
        self.folder = folder
        self.limits = limits
    }

    package func current(in corpus: JournalCorpus, language: InterfaceLanguage) throws -> [WikiNote] {
        var (state, edition) = try read()
        if invalidate(&state, in: corpus) {
            try publish(state, replacing: edition, language: language)
        } else if let edition {
            try removeObsoleteEditions(keeping: edition)
        }
        return state.notes
    }

    package func ingest(_ note: WikiNote, in corpus: JournalCorpus, language: InterfaceLanguage) throws -> [WikiNote] {
        guard note.hasValidStructure, note.sources.allSatisfy(corpus.containsCurrent) else { throw WikiError.staleSources }
        var (state, edition) = try read()
        _ = invalidate(&state, in: corpus)
        state.notes.removeAll { $0.id == note.id }
        guard state.notes.count < limits.wikiNotes else { throw WikiError.capacity }
        state.notes.insert(note, at: 0)
        state.events.append(WikiEvent(kind: .ingest, date: note.updatedAt, count: 1))
        try publish(state, replacing: edition, language: language)
        return state.notes
    }

    private func invalidate(_ state: inout State, in corpus: JournalCorpus) -> Bool {
        let count = state.notes.count
        var verified: [WikiReference: Bool] = [:]
        state.notes.removeAll { note in
            note.sources.contains { reference in
                if let matches = verified[reference] { return !matches }
                let matches = corpus.containsCurrent(reference)
                verified[reference] = matches
                return !matches
            }
        }
        let removed = count - state.notes.count
        guard removed > 0 else { return false }
        state.events.append(WikiEvent(kind: .invalidate, date: .now, count: removed))
        return true
    }

    private var pointer: URL { folder.appendingPathComponent("current") }

    private func read() throws -> (State, UUID?) {
        guard try directoryExists(folder) else { return (State(), nil) }
        guard let data = try readFile(pointer, maxBytes: 36) else {
            try removeObsoleteEditions(keeping: nil)
            return (State(), nil)
        }
        guard let edition = UUID(uuidString: String(decoding: data, as: UTF8.self)) else { throw WikiError.unavailable }
        let directory = editionFolder(edition)
        guard try directoryExists(directory),
              let data = try readFile(directory.appendingPathComponent("state.json"), maxBytes: limits.wikiStateBytes),
              let state = try? JSONDecoder().decode(State.self, from: data),
              state.notes.count <= limits.wikiNotes,
              Set(state.notes.map(\.id)).count == state.notes.count,
              state.notes.allSatisfy(\.hasValidStructure) else { throw WikiError.unavailable }
        return (state, edition)
    }

    private func publish(_ state: State, replacing old: UUID?, language: InterfaceLanguage) throws {
        let data = try JSONEncoder().encode(state)
        guard data.count <= limits.wikiStateBytes else { throw WikiError.capacity }
        if try !directoryExists(folder) { try makeDirectory(folder) }
        let id = UUID()
        let directory = editionFolder(id)
        try makeDirectory(directory)
        var published = false
        defer { if !published { try? manager.removeItem(at: directory) } }
        try makeDirectory(directory.appendingPathComponent("themes"))
        try makeDirectory(directory.appendingPathComponent("notes"))
        try write(data, to: directory.appendingPathComponent("state.json"))
        for (name, value) in WikiMarkdown(language: language).files(notes: state.notes, events: state.events) {
            try write(Data(value.utf8), to: directory.appendingPathComponent(name))
        }
        try publishPointer(id)
        published = true
        // A crash before publishing leaves the previous edition readable. Afterwards, cleanup also runs on load.
        if let old { try? manager.removeItem(at: editionFolder(old)) }
        try? removeObsoleteEditions(keeping: id)
    }

    private func publishPointer(_ id: UUID) throws {
        let staged = folder.appendingPathComponent("pointer-\(id.uuidString.lowercased())")
        defer { try? manager.removeItem(at: staged) }
        try write(Data(id.uuidString.utf8), to: staged)
        guard rename(staged.path, pointer.path) == 0 else { throw WikiError.unavailable }
    }

    private func editionFolder(_ id: UUID) -> URL {
        folder.appendingPathComponent("edition-\(id.uuidString.lowercased())", isDirectory: true)
    }

    private func removeObsoleteEditions(keeping active: UUID?) throws {
        for child in try manager.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) {
            let name = child.lastPathComponent
            if name.hasPrefix("pointer-"), UUID(uuidString: String(name.dropFirst(8))) != nil {
                try manager.removeItem(at: child)
                continue
            }
            guard name.hasPrefix("edition-"), let id = UUID(uuidString: String(name.dropFirst(8))),
                  id != active, try directoryExists(child) else { continue }
            try manager.removeItem(at: child)
        }
    }

    private func directoryExists(_ url: URL) throws -> Bool {
        var info = stat()
        guard lstat(url.path, &info) == 0 else {
            if errno == ENOENT { return false }
            throw WikiError.unavailable
        }
        guard (info.st_mode & S_IFMT) == S_IFDIR, info.st_uid == geteuid(), (info.st_mode & 0o077) == 0 else {
            throw WikiError.unavailable
        }
        return true
    }

    private func makeDirectory(_ url: URL) throws {
        try manager.createDirectory(at: url, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
    }

    private func readFile(_ url: URL, maxBytes: Int) throws -> Data? {
        let descriptor = open(url.path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK)
        guard descriptor >= 0 else {
            if errno == ENOENT { return nil }
            throw WikiError.unavailable
        }
        let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        var info = stat()
        guard fstat(descriptor, &info) == 0, (info.st_mode & S_IFMT) == S_IFREG,
              info.st_uid == geteuid(), info.st_nlink == 1, (info.st_mode & 0o077) == 0,
              info.st_size <= maxBytes else { throw WikiError.unavailable }
        let data = try handle.read(upToCount: maxBytes + 1) ?? Data()
        guard data.count <= maxBytes else { throw WikiError.unavailable }
        return data
    }

    private func write(_ data: Data, to url: URL) throws {
        // The entire edition is prepared in a private directory. The pointer is the only commit point.
        try data.write(to: url, options: .atomic)
        try manager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
}
