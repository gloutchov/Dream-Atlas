import DreamAtlasBlog
import DreamAtlasCore
import SwiftUI

struct BlogPastPublicationView: View {
    let dreams: [DreamSummary]
    let destination: PagesDestination
    let language: InterfaceLanguage
    let save: (BlogPublicationPost, Int) throws -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var selectedID: UUID?
    @State private var title: String
    @State private var year: String
    @State private var failed = false

    init(dreams: [DreamSummary], initialID: UUID?, records: [UUID: BlogPublicationHistory.Record],
         destination: PagesDestination, language: InterfaceLanguage, save: @escaping (BlogPublicationPost, Int) throws -> Void) {
        self.dreams = dreams
        self.language = language
        self.destination = destination
        self.save = save
        self.records = records
        let record = initialID.flatMap { records[$0] }
        _selectedID = State(initialValue: initialID)
        _title = State(initialValue: record?.title ?? dreams.first(where: { $0.id == initialID })?.title ?? "")
        _year = State(initialValue: record.map { String($0.year) } ?? "")
    }

    private let records: [UUID: BlogPublicationHistory.Record]

    private var validYear: Int? {
        guard year.utf8.count == 4, year.utf8.allSatisfy({ (48...57).contains($0) }),
              let value = Int(year), (1...BlogPublicationHistory.currentYear).contains(value) else { return nil }
        return value
    }

    private var publishedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(text(.registerPublication)).font(.title2.bold())
            Text(verbatim: destination.name).foregroundStyle(.secondary)
            Text(text(.registerHelp)).fixedSize(horizontal: false, vertical: true)
            Form {
                Picker(text(.savedDreams), selection: $selectedID) {
                    Text(text(.chooseDream)).tag(nil as UUID?)
                    ForEach(dreams) { Text($0.title).tag(Optional($0.id)) }
                }
                TextField(text(.publishedTitle), text: $title)
                TextField(text(.publishedYear), text: $year)
            }
            .onChange(of: selectedID) { _, id in
                let record = id.flatMap { records[$0] }
                title = record?.title ?? dreams.first(where: { $0.id == id })?.title ?? ""
                year = record.map { String($0.year) } ?? ""
                failed = false
            }
            if failed {
                Label(text(.historyFailed), systemImage: "exclamationmark.circle")
                    .foregroundStyle(.red)
            }
            HStack {
                Spacer()
                Button(text(.close)) { dismiss() }.keyboardShortcut(.cancelAction)
                Button(text(.confirmPublication), action: commit)
                    .buttonStyle(.borderedProminent)
                    .disabled(selectedID == nil || validYear == nil || publishedTitle.isEmpty || publishedTitle.count > BlogPublicationHistory.maximumTitleCharacters)
            }
        }
        .padding(22)
        .frame(width: 520)
    }

    private func commit() {
        guard let selectedID, let year = validYear else { return }
        do {
            try save(BlogPublicationPost(id: selectedID, title: publishedTitle), year)
            dismiss()
        } catch { failed = true }
    }

    private func text(_ string: BlogString) -> String { string.text(in: language) }
}
