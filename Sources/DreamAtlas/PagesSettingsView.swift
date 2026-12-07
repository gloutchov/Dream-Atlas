import DreamAtlasCore
import DreamAtlasPages
import SwiftUI
import UniformTypeIdentifiers

struct PagesSettingsView: View {
    private enum Feedback {
        case saved, importFailed, issue(PagesError)
    }

    let language: InterfaceLanguage
    @Environment(PagesPreferences.self) private var preferences
    @State private var owner = ""
    @State private var repository = ""
    @State private var repositoryID = ""
    @State private var token = ""
    @State private var hasToken = false
    @State private var showingFinder = false
    @State private var readingClone = false
    @State private var askingToRemoveToken = false
    @State private var removalDestination: PagesDestination?
    @State private var feedback: Feedback?

    private var target: PagesRepository? {
        PagesRepository(owner: trimmed(owner), repository: trimmed(repository))
    }

    private var destination: PagesDestination? {
        guard let target, let id = Int64(trimmed(repositoryID)) else { return nil }
        return PagesDestination(repository: target, repositoryID: id)
    }

    var body: some View {
        Form {
            Section(text(.destinationHeading)) {
                TextField(text(.owner), text: $owner)
                TextField(text(.repository), text: $repository)
                TextField(text(.repositoryID), text: $repositoryID)
                if let target, let url = URL(string: "https://api.github.com/repos/\(target.name)") {
                    Link(text(.findID), destination: url)
                }
                Button(text(.importGit)) { showingFinder = true }
                    .disabled(readingClone)
            }
            .disabled(readingClone)
            Section(text(.tokenHeading)) {
                SecureField(text(.token), text: $token)
                Text(text(.tokenHelp)).foregroundStyle(.secondary)
                if let url = URL(string: "https://github.com/settings/personal-access-tokens/new") {
                    Link(text(.createToken), destination: url)
                }
                if hasToken, let destination, destination == preferences.destination {
                    LabeledContent {
                        Button(text(.removeToken), role: .destructive) {
                            removalDestination = destination
                            askingToRemoveToken = true
                        }
                    } label: {
                        Label(text(.savedToken), systemImage: "lock")
                    }
                }
            }
            Section {
                HStack {
                    status
                    Spacer()
                    Button(text(.saveSettings), action: save)
                        .buttonStyle(.borderedProminent)
                        .disabled(destination == nil || readingClone ||
                                  (destination == preferences.destination && trimmed(token).isEmpty))
                }
            }
        }
        .formStyle(.grouped)
        .onAppear(perform: load)
        .onChange(of: preferences.destination) { _, _ in load() }
        .fileImporter(isPresented: $showingFinder, allowedContentTypes: [.folder], onCompletion: importClone)
        .confirmationDialog(text(.confirmRemoval), isPresented: $askingToRemoveToken,
                            titleVisibility: .visible, presenting: removalDestination) { destination in
            Button(text(.removeToken), role: .destructive) { removeToken(for: destination) }
            Button(text(.cancel), role: .cancel) {}
        } message: { destination in
            Text(destination.name)
        }
    }

    @ViewBuilder private var status: some View {
        if readingClone {
            ProgressView().controlSize(.small).accessibilityLabel(text(.importGit))
        } else {
            switch feedback {
            case .saved: Label(text(.settingsSaved), systemImage: "checkmark.circle")
            case .importFailed: Text(text(.importFailed)).foregroundStyle(.red)
            case let .issue(error): Text(text(.issue(error))).foregroundStyle(.red)
            case nil: EmptyView()
            }
        }
    }

    private func load() {
        owner = preferences.destination?.owner ?? ""
        repository = preferences.destination?.repository ?? ""
        repositoryID = preferences.destination.map { String($0.repositoryID) } ?? ""
        token = ""
        updateTokenStatus()
    }

    private func updateTokenStatus() {
        hasToken = false
        guard let destination = preferences.destination else { return }
        do { hasToken = try preferences.credentials(for: destination).exists() }
        catch { feedback = .issue(.keychain) }
    }

    private func save() {
        guard let destination else { return }
        defer { token = "" }
        do {
            try preferences.save(destination, token: trimmed(token))
            feedback = .saved
            updateTokenStatus()
        } catch {
            feedback = .issue((error as? PagesError) ?? .invalidResponse)
        }
    }

    private func removeToken(for destination: PagesDestination) {
        do {
            try preferences.credentials(for: destination).remove()
            token = ""
            feedback = nil
            updateTokenStatus()
        } catch { feedback = .issue(.keychain) }
    }

    private func importClone(_ result: Result<URL, any Error>) {
        guard case let .success(folder) = result else { return }
        readingClone = true
        feedback = nil
        Task {
            let imported = await Task.detached(priority: .userInitiated) {
                GitPagesImport.repository(in: folder)
            }.value
            readingClone = false
            guard let imported else {
                feedback = .importFailed
                return
            }
            if target?.name.lowercased() != imported.name.lowercased() {
                repositoryID = ""
                token = ""
            }
            owner = imported.owner
            repository = imported.repository
        }
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func text(_ key: BlogPagesString) -> String { key.text(in: language) }
}
