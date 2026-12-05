import DreamAtlasCore
import SwiftUI

struct CorrelationMapView: View {
    let graph: CorrelationGraph
    let origin: UUID
    let language: InterfaceLanguage
    let openInJournal: (UUID) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var centeredDream: UUID?
    @State private var preferredTag: String?
    @State private var query = ""
    @AccessibilityFocusState private var focusOnCenter: Bool

    private var center: UUID { centeredDream ?? origin }

    var body: some View {
        let neighborhood = graph.neighborhood(of: center, preferredTag: preferredTag)
        VStack(spacing: 0) {
            header
            Divider()
            if let neighborhood {
                diagram(neighborhood)
            } else {
                ContentUnavailableView(text(.openFailed), systemImage: "exclamationmark.circle")
            }
        }
        .frame(minWidth: 455, idealWidth: 640, minHeight: 400, idealHeight: 560)
    }

    private var header: some View {
        HStack {
            Text(text(.correlationMap)).font(.headline).accessibilityAddTraits(.isHeader)
            Spacer()
            Button(text(.close), action: { dismiss() }).keyboardShortcut(.cancelAction)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .accessibilityElement(children: .contain)
    }

    private func diagram(_ neighborhood: CorrelationGraph.Neighborhood) -> some View {
        ScrollViewReader { scroll in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top) {
                        CorrelationDreamNode(dream: neighborhood.dream, locale: locale)
                            .font(.title3)
                            .accessibilityElement(children: .combine)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityFocused($focusOnCenter)
                        Spacer()
                        Button(text(.openInJournal), systemImage: "book") { openInJournal(center) }
                            .fixedSize()
                    }
                    .padding(12)
                    .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 9))
                    .id("center")

                    if center != origin {
                        Button(text(.returnToOrigin), systemImage: "arrow.uturn.backward") {
                            preferredTag = nil
                            recenter(on: origin)
                        }
                        .buttonStyle(.link)
                    }

                    if let activeTag = neighborhood.activeTag {
                        CorrelationDiagram(
                            tags: neighborhood.sharedTags, activeTag: activeTag,
                            matches: neighborhood.matchingDreams(query, locale: locale), query: $query,
                            language: language, chooseTag: { preferredTag = $0 },
                            centerOnDream: { id in
                                preferredTag = activeTag.name
                                recenter(on: id)
                            }
                        )
                    } else {
                        ContentUnavailableView(text(neighborhood.dream.tags.isEmpty ? .dreamHasNoTags : .noSharedTags),
                                               systemImage: "point.3.connected.trianglepath.dotted")
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(20)
            }
            .onChange(of: center) {
                scroll.scrollTo("center", anchor: .top)
                focusOnCenter = true
            }
        }
    }

    private func recenter(on dream: UUID) {
        centeredDream = dream
        query = ""
    }

    private func text(_ string: InterfaceString) -> String { string.text(in: language) }
}
