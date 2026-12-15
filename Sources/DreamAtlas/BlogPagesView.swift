import DreamAtlasBlog
import DreamAtlasCore
import DreamAtlasPages
import SwiftUI

struct BlogPagesView: View {
    let site: BlogSite
    let language: InterfaceLanguage
    @Environment(\.dismiss) private var dismiss
    @State private var model: BlogPagesModel
    init(site: BlogSite, destination: PagesDestination, language: InterfaceLanguage, timeout: Int, history: BlogPublicationHistory) {
        self.site = site
        self.language = language
        _model = State(initialValue: BlogPagesModel(destination: destination, timeout: timeout, history: history))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(text(.heading)).font(.title2.bold())
            summary
            Divider()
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
                        .disabled(model.working)
                }
            }
        }
        .padding(22)
        .frame(width: 520)
        .interactiveDismissDisabled(model.working)
        .onDisappear { model.cancel() }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(site.title).font(.headline)
            if let url = URL(string: "https://github.com/\(model.destination.name)") {
                Link("\(model.destination.name) · main /docs", destination: url)
            }
            Text(text(.summary(site.postTitles.count, site.files.count, site.byteCount))).foregroundStyle(.secondary)
            if site.postTitles.count > 4 {
                ScrollView { titles }.frame(height: 92)
            } else {
                titles
            }
            if site.archivedPostCount > 0 {
                Text(BlogString.archiveCount(site.archivedPostCount).text(in: language))
                    .foregroundStyle(.secondary)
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

    @ViewBuilder private var status: some View {
        if let progress = model.progress {
            switch progress {
            case .checking: ProgressView(text(.checking))
            case let .uploading(done, total, bytes):
                ProgressView(value: Double(done), total: Double(total)) { Text(text(.uploading(done, total, bytes))) }
            case let .committing(bytes): ProgressView(text(.committing(bytes)))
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
        if let receipt = model.receipt {
            Text(text(.uploaded(receipt.uploadedBytes))).foregroundStyle(.secondary)
        }
        if model.historyWriteFailed {
            Label(BlogString.historyFailed.text(in: language), systemImage: "exclamationmark.circle")
                .foregroundStyle(.red)
        }
        if let error = model.error {
            Label(text(.issue(error)), systemImage: "exclamationmark.circle").foregroundStyle(.red)
        }
    }

    private func text(_ string: BlogPagesString) -> String { string.text(in: language) }
}
