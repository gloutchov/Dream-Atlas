import DreamAtlasCore
import SwiftUI

struct JournalTransferReview: View {
    let transfer: JournalAssistantWorkspace.Transfer
    let language: InterfaceLanguage
    let send: (Bool) -> Bool

    @Environment(\.dismiss) private var dismiss
    @State private var wikiApproved = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(text(.transfer), systemImage: "cloud").font(.headline)
            Text(verbatim: "\(transfer.connection.provider) · \(transfer.connection.model)")
            Text(verbatim: transfer.connection.host).foregroundStyle(.secondary)
            Text(text(.reviewText)).fixedSize(horizontal: false, vertical: true)
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: transfer.request.instructions)
                    Text(verbatim: transfer.request.input)
                        .accessibilityIdentifier("journal-transfer-payload")
                }
                .font(.callout.monospaced())
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
            }
            .frame(height: 220)
            .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 6))

            if transfer.request.includesWiki {
                Toggle(text(.authorizeWiki), isOn: $wikiApproved)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("journal-transfer-consent-wiki")
            }

            HStack {
                Spacer()
                Button(text(.cancel)) { dismiss() }.keyboardShortcut(.cancelAction)
                Button(text(.send)) {
                    if send(wikiApproved) { dismiss() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(transfer.request.includesWiki && !wikiApproved)
                .accessibilityIdentifier("journal-transfer-confirm")
            }
        }
        .padding(18)
        .frame(width: 580)
    }

    private func text(_ key: JournalAssistantString) -> String { key.text(language) }
}
