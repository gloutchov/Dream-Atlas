import DreamAtlasCore
import SwiftUI

struct InterpretationArchiveRow: View {
    let title: String
    let interpretation: DreamInterpretation
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(verbatim: title).fontWeight(.semibold).lineLimit(1)
            Text(interpretation.createdAt, format: .dateTime.day().month().year().hour().minute().locale(locale))
                .font(.caption).foregroundStyle(.secondary)
            Text(verbatim: interpretation.content.tags.map { "#" + $0 }.joined(separator: " · "))
                .font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
        .padding(.vertical, 4)
    }
}

struct InterpretationReader: View {
    let title: String
    let interpretation: DreamInterpretation
    @Environment(\.locale) private var locale
    let language: InterfaceLanguage
    let openDream: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top) {
                    Text(verbatim: title).font(.title2.bold()).textSelection(.enabled)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 12)
                    Button(InterpretationString.openDream.text(language), systemImage: "book", action: openDream)
                }
                Text(interpretation.createdAt, format: .dateTime.day().month().year().hour().minute().locale(locale))
                    .foregroundStyle(.secondary)
                Text(verbatim: interpretation.content.tags.map { "#" + $0 }.joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                Divider()
                Text(verbatim: interpretation.content.text)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(22)
        }
    }
}
