import DreamAtlasCore
import SwiftUI

struct CorrelationDreamNode: View {
    let dream: DreamSummary
    let locale: Locale

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: "moon.stars").foregroundStyle(.secondary).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(dream.title).fontWeight(.semibold).lineLimit(2).multilineTextAlignment(.leading)
                Text(DreamDay.formatted(dream.date, locale: locale))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
