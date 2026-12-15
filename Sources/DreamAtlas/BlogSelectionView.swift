import DreamAtlasCore
import SwiftUI

struct BlogSelectionView: View {
    private struct YearGroup: Identifiable {
        let year: Int
        let dreams: [DreamSummary]
        var id: Int { year }
    }

    let dreams: [DreamSummary]
    let composer: BlogComposer
    let language: InterfaceLanguage
    @Environment(\.locale) private var locale

    private var groups: [YearGroup] {
        let grouped = Dictionary(grouping: dreams) { DreamDay.calendar.component(.year, from: $0.date) }
        return grouped.map { YearGroup(year: $0.key, dreams: $0.value) }
            .sorted { $0.year > $1.year }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(text(.savedDreams)).font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text(text(dreams.isEmpty ? .noDreams : .selectionHelp))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            groupToggle(text(.selectAll), dreams: dreams).disabled(dreams.isEmpty)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(groups) { group in
                        groupToggle(String(group.year), dreams: group.dreams)
                            .font(.headline)
                            .padding(.vertical, 8)
                            .accessibilityAddTraits(.isHeader)
                        ForEach(group.dreams) { dream in
                            dreamToggle(dream)
                                .padding(.leading, 14)
                                .padding(.vertical, 8)
                            Divider()
                        }
                    }
                }
            }
        }
    }

    private func groupToggle(_ title: String, dreams: [DreamSummary]) -> some View {
        Toggle(title, sources: dreams.map { binding(for: $0.id) }, isOn: \.self).toggleStyle(.checkbox)
    }

    private func binding(for id: UUID) -> Binding<Bool> {
        Binding(get: { composer.includes(id) }, set: { composer.select($0, dreamID: id) })
    }

    private func dreamToggle(_ dream: DreamSummary) -> some View {
        Toggle(isOn: binding(for: dream.id)) {
            VStack(alignment: .leading, spacing: 2) {
                Text(dream.title)
                Text(DreamDay.formatted(dream.date, locale: locale))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .toggleStyle(.checkbox)

    }

    private func text(_ string: BlogString) -> String { string.text(in: language) }
}
