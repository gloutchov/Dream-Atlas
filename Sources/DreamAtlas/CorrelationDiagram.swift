import DreamAtlasCore
import SwiftUI

struct CorrelationDiagram: View {
    let tags: [CorrelationGraph.SharedTag]
    let activeTag: CorrelationGraph.SharedTag
    let matches: [DreamSummary]
    @Binding var query: String
    let language: InterfaceLanguage
    let chooseTag: (String) -> Void
    let centerOnDream: (UUID) -> Void

    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 8) {
                Text(text(.sharedTags)).font(.subheadline.bold()).accessibilityAddTraits(.isHeader)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 146), spacing: 8)], spacing: 8) {
                    ForEach(tags) { tag in tagButton(tag) }
                }
            }
            .padding(.bottom, 6)

            HStack {
                Text(text(.relatedDreams)).font(.subheadline.bold()).accessibilityAddTraits(.isHeader)
                Spacer()
                TextField(text(.filterRelatedDreams), text: $query)
                    .accessibilityLabel(text(.filterRelatedDreams))
                    .frame(maxWidth: 250)
            }

            if matches.isEmpty {
                ContentUnavailableView(text(.noResults), systemImage: "magnifyingglass")
            } else {
                branch
            }
        }
    }

    private func tagButton(_ tag: CorrelationGraph.SharedTag) -> some View {
        let isSelected = tag == activeTag
        let count = tag.dreamCount.formatted(.number.locale(locale))
        return Button {
            chooseTag(tag.name)
        } label: {
            HStack(spacing: 5) {
                if isSelected { Image(systemName: "checkmark").font(.caption.bold()) }
                Text("#" + tag.name).lineLimit(1)
                Spacer(minLength: 4)
                Text(count).monospacedDigit().foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.bordered)
        .tint(isSelected ? Color.accentColor : Color.secondary)
        .accessibilityLabel("#" + tag.name)
        .accessibilityValue(text(.relatedDreams) + ", " + count)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .help("#" + tag.name)
    }

    private var branch: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            Label("#" + activeTag.name, systemImage: "tag")
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Color.accentColor.opacity(0.12), in: Capsule())
            ForEach(matches) { dream in
                Button {
                    centerOnDream(dream.id)
                } label: {
                    HStack(spacing: 12) {
                        CorrelationDreamNode(dream: dream, locale: locale)
                            .layoutPriority(1)
                        Spacer()
                        Text("#" + activeTag.name)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .frame(maxWidth: 140)
                        Image(systemName: "arrow.turn.down.right").foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(4)
                }
                .buttonStyle(.bordered)
                .accessibilityLabel(dream.title + ", " + text(.connectedThrough) + " #" + activeTag.name)
                .accessibilityValue(DreamDay.formatted(dream.date, locale: locale))
                .accessibilityHint(text(.centerOnDream))
                .help(dream.title)
                .padding(.vertical, 4)
                .padding(.leading, 25)
                .background(alignment: .leading) {
                    CorrelationConnector(isLast: dream.id == matches.last?.id)
                        .stroke(.secondary.opacity(0.45), lineWidth: 1)
                        .frame(width: 17)
                        .padding(.leading, 8)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
            }
        }
    }

    private func text(_ string: InterfaceString) -> String { string.text(in: language) }
}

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

private struct CorrelationConnector: Shape {
    let isLast: Bool

    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.minX, y: isLast ? rect.midY : rect.maxY))
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
    }
}
