import DreamAtlasBlog
import DreamAtlasCore
import DreamAtlasPages
import SwiftUI

struct BlogPagesView: View {
    let site: BlogSite
    let language: InterfaceLanguage
    @Environment(\.dismiss) private var dismiss
    @State private var model: BlogPagesModel
    @State private var token = ""
    @State private var replacingToken = false
    @State private var askingToRemoveToken = false

    init(site: BlogSite, destination: PagesDestination, language: InterfaceLanguage) {
        self.site = site
        self.language = language
        _model = State(initialValue: BlogPagesModel(destination: destination))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(text(.heading)).font(.title2.bold())
            summary
            Divider()
            if model.receipt == nil {
                tokenSection
            }
            status
            HStack {
                Spacer()
                if model.working {
                    Button(text(.stop), action: model.cancel)
                } else {
                    Button(text(.close)) { dismiss() }.keyboardShortcut(.cancelAction)
                }
                if model.receipt == nil {
                    Button(text(.confirm)) { model.publish(site) }
                        .buttonStyle(.borderedProminent)
                        .disabled(!model.hasToken || replacingToken || model.working)
                }
            }
        }
        .padding(22)
        .frame(width: 520)
        .task { model.readTokenStatus() }
        .interactiveDismissDisabled(model.working)
        .onDisappear { model.cancel() }
        .confirmationDialog(text(.confirmRemoval), isPresented: $askingToRemoveToken, titleVisibility: .visible) {
            Button(text(.removeToken), role: .destructive, action: model.removeToken)
            Button(text(.cancel), role: .cancel) {}
        }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(site.title).font(.headline)
            if let url = URL(string: "https://github.com/\(model.destination.name)") {
                Link("\(model.destination.name) · main /docs", destination: url)
            }
            Text(text(.summary(site.postTitles.count, site.files.count))).foregroundStyle(.secondary)
            if site.postTitles.count > 4 {
                ScrollView { titles }.frame(height: 92)
            } else {
                titles
            }
            Text(text(.exposure)).fixedSize(horizontal: false, vertical: true)
        }
    }

    private var titles: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(site.postTitles.enumerated()), id: \.offset) { _, title in
                Text(title).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var tokenSection: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(text(.tokenHeading)).font(.headline)
            if model.hasToken && !replacingToken {
                HStack {
                    Label(text(.savedToken), systemImage: "lock")
                    Spacer()
                    Menu {
                        Button(text(.replaceToken)) { replacingToken = true }
                        Button(text(.removeToken), role: .destructive) { askingToRemoveToken = true }
                    } label: { Image(systemName: "ellipsis.circle") }
                    .accessibilityLabel(text(.tokenHeading))
                    .fixedSize()
                }
            } else {
                Text(text(.tokenHelp)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                if let url = URL(string: "https://github.com/settings/personal-access-tokens/new") {
                    Link(text(.createToken), destination: url)
                }
                HStack {
                    SecureField(text(.token), text: $token)
                    Button(text(.saveToken)) {
                        model.saveToken(token)
                        token = ""
                        if model.error == nil { replacingToken = false }
                    }
                    .disabled(token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    if replacingToken { Button(text(.cancel)) { token = ""; replacingToken = false } }
                }
            }
        }
        .disabled(model.working)
    }

    @ViewBuilder private var status: some View {
        if let progress = model.progress {
            switch progress {
            case .checking: ProgressView(text(.checking))
            case let .uploading(done, total):
                ProgressView(value: Double(done), total: Double(total)) { Text(text(.uploading(done, total))) }
            case .committing: ProgressView(text(.committing))
            }
        } else if model.checkingBuild {
            ProgressView(text(.checkingBuild))
        } else if let receipt = model.receipt {
            switch model.build {
            case .waiting:
                HStack {
                    Text(text(.waiting))
                    Button(text(.checkBuild), action: model.refresh)
                }
            case .published:
                HStack {
                    Label(text(.built), systemImage: "checkmark.circle")
                    Link(text(.openSite), destination: receipt.editionURL)
                }
            case .failed:
                Label(text(.failed), systemImage: "exclamationmark.circle")
            }
        }
        if let error = model.error {
            Label(text(.issue(error)), systemImage: "exclamationmark.circle").foregroundStyle(.red)
        }
    }

    private func text(_ string: BlogPagesString) -> String { string.text(in: language) }
}
