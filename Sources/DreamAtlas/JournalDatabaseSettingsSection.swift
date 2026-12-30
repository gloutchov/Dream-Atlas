import AppKit
import DreamAtlasCore
import DreamAtlasStorage
import SwiftUI
import UniformTypeIdentifiers

struct JournalDatabaseSettingsSection: View {
    private enum Destination { case database, backup }

    let language: InterfaceLanguage
    @Environment(JournalDatabaseSettings.self) private var database
    @State private var destination: Destination = .database
    @State private var choosing = false
    @State private var issue: JournalDatabaseString?

    var body: some View {
        Section(text(.section)) {
            if let path = database.databasePath {
                VStack(alignment: .leading, spacing: 4) {
                    Text(text(.location))
                    pathLabel(path)
                }
            }
            HStack {
                Button(text(.chooseFolder)) { choose(.database) }
                Button(text(.createBackup)) { choose(.backup) }
            }
            .disabled(database.databaseURL == nil || database.operation != nil)
            if let pending = database.pendingPath {
                VStack(alignment: .leading, spacing: 5) {
                    Text(text(.pending))
                    pathLabel(pending)
                    Button(text(.cancelMove)) { cancelMove() }
                        .disabled(database.databaseURL == nil || database.operation != nil)
                }
            }
            if database.operation == .backingUp {
                ProgressView(text(.backingUp))
                    .controlSize(.small)
            }
            if let backup = database.lastBackup {
                VStack(alignment: .leading, spacing: 5) {
                    Text(text(.backedUp))
                    pathLabel(backup.path)
                    Button(text(.showBackup)) { NSWorkspace.shared.activateFileViewerSelecting([backup]) }
                }
            }
            if let issue = issue ?? (database.relocationFailed ? .relocationFailed : nil) {
                Text(text(issue)).foregroundStyle(.red)
            }
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.folder], onCompletion: selected)
    }

    private func pathLabel(_ path: String) -> some View {
        Text(path)
            .font(.caption)
            .foregroundStyle(.secondary)
            .textSelection(.enabled)
            .lineLimit(2)
            .truncationMode(.middle)
            .help(path)
    }

    private func choose(_ kind: Destination) {
        issue = nil
        destination = kind
        choosing = true
    }

    private func selected(_ result: Result<URL, any Error>) {
        do {
            let folder = try result.get()
            switch destination {
            case .database:
                try database.choose(folder)
            case .backup:
                Task {
                    do { try await database.backup(to: folder) }
                    catch { issue = .backupFailed }
                }
            }
        } catch JournalDatabaseSettingsError.notLocal {
            issue = .notLocal
        } catch {
            if (error as NSError).code != NSUserCancelledError {
                issue = destination == .database ? .chooseFailed : .backupFailed
            }
        }
    }

    private func cancelMove() {
        do {
            try database.cancelPending()
            issue = nil
        } catch {
            issue = .chooseFailed
        }
    }

    private func text(_ key: JournalDatabaseString) -> String { key.text(language) }
}
