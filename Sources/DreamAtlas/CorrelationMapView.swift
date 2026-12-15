import DreamAtlasCore
import SwiftUI

struct CorrelationMapView: View {
    let graph: CorrelationGraph
    let origin: UUID
    let language: InterfaceLanguage
    var interpretations = false
    let openInJournal: (UUID) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var centeredDream: UUID?
    @State private var preferredTag: String?
    @State private var query = ""
    @State private var yaw = 0.0
    @State private var pitch = 0.0
    @State private var zoom = 1.0
    @AccessibilityFocusState private var focusOnCenter: Bool

    private var center: UUID { centeredDream ?? origin }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(mapText(.correlationMap, .map)).font(.headline).accessibilityAddTraits(.isHeader)
                Spacer()
                Button(text(.close), action: { dismiss() }).keyboardShortcut(.cancelAction)
            }
            .padding(14)
            Divider()
            if let neighborhood = graph.neighborhood(of: center) {
                map(neighborhood)
            } else {
                ContentUnavailableView(text(.openFailed), systemImage: "exclamationmark.circle")
            }
        }
        .frame(minWidth: 700, idealWidth: 940, minHeight: 470, idealHeight: 620)
    }

    private func map(_ neighborhood: CorrelationGraph.Neighborhood) -> some View {
        let tags = neighborhood.sharedTags
        let matchingTags = tags.filter { preferredTag == nil || $0.name == preferredTag }
        let matches = graph.relatedDreams(of: center, tags: matchingTags).filter { $0.matches(query, locale: locale) }
        let visibleTags = Array(matchingTags.prefix(CorrelationSpatialGraph.tagLimit))
        let visibleTagNames = Set(visibleTags.map(\.name))
        let visibleDreams = matches.lazy.filter { !$0.tags.isDisjoint(with: visibleTagNames) }
            .prefix(CorrelationSpatialGraph.dreamLimit)
        let scene = CorrelationSpatialGraph(center: center, title: neighborhood.dream.title,
                                            tags: visibleTags.map(\.name),
                                            dreams: visibleDreams.map { ($0.id, $0.title, $0.tags) })
        return HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                CorrelationCanvas(graph: scene, selectedTag: preferredTag, yaw: $yaw, pitch: $pitch, zoom: $zoom,
                                  select: selectNode)
                if visibleDreams.count < matches.count || visibleTags.count < matchingTags.count {
                    Text(text(.graphLimited)).font(.caption).foregroundStyle(.secondary)
                }
                cameraControls
            }
            .padding(14)
            Divider()
            inspector(neighborhood, matches: matches)
                .frame(width: 252)
                .padding(14)
        }
    }

    private var cameraControls: some View {
        HStack(spacing: 10) {
            Button(text(.rotateLeft), systemImage: "rotate.left") { yaw -= .pi / 8 }
                .labelStyle(.iconOnly)
                .help(text(.rotateLeft))
            Button(text(.rotateRight), systemImage: "rotate.right") { yaw += .pi / 8 }
                .labelStyle(.iconOnly)
                .help(text(.rotateRight))
            Slider(value: $zoom, in: 0.6...2.2) { Text(text(.graphZoom)) }
                .frame(maxWidth: 200)
            Spacer()
            Button(text(.resetCamera)) { yaw = 0; pitch = 0; zoom = 1 }
        }
    }

    private func inspector(_ neighborhood: CorrelationGraph.Neighborhood, matches: [DreamSummary]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            CorrelationDreamNode(dream: neighborhood.dream, locale: locale, showsTime: interpretations)
                .font(.title3)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($focusOnCenter)
            Button(mapText(.openInJournal, .openInterpretation), systemImage: "book") { openInJournal(center) }
            if center != origin {
                Button(mapText(.returnToOrigin, .returnToOrigin), systemImage: "arrow.uturn.backward") { recenter(on: origin) }
            }
            Divider()
            if neighborhood.sharedTags.isEmpty {
                ContentUnavailableView(mapText(neighborhood.dream.tags.isEmpty ? .dreamHasNoTags : .noSharedTags, .noSharedTags),
                                       systemImage: "point.3.connected.trianglepath.dotted")
            } else {
                Picker(text(.sharedTags), selection: $preferredTag) {
                    Text(text(.allGraphTags)).tag(nil as String?)
                    ForEach(neighborhood.sharedTags) { tag in
                        Text("#\(tag.name)").tag(Optional(tag.name))
                    }
                }
                TextField(mapText(.filterRelatedDreams, .filterRelated), text: $query)
                if matches.isEmpty {
                    ContentUnavailableView(text(.noResults), systemImage: "magnifyingglass")
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 5) {
                            ForEach(matches) { dream in
                                Button { recenter(on: dream.id) } label: {
                                    VStack(alignment: .leading, spacing: 3) {
                                        CorrelationDreamNode(dream: dream, locale: locale, showsTime: interpretations)
                                        Text(sharedTags(between: neighborhood.dream, and: dream))
                                            .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(5)
                                }
                                .buttonStyle(.bordered)
                                .accessibilityHint(mapText(.centerOnDream, .center))
                            }
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .onChange(of: center) { focusOnCenter = true }
    }

    private func sharedTags(between origin: DreamSummary, and dream: DreamSummary) -> String {
        if let preferredTag { return "#" + preferredTag }
        return origin.tags.intersection(dream.tags).sorted().map { "#" + $0 }.joined(separator: " · ")
    }

    private func selectNode(_ id: CorrelationSpatialGraph.NodeID) {
        switch id {
        case let .dream(id):
            if id != center { recenter(on: id) }
        case let .tag(name):
            preferredTag = preferredTag == name ? nil : name
        }
    }

    private func recenter(on dream: UUID) {
        centeredDream = dream
        preferredTag = nil
        query = ""
    }

    private func mapText(_ dream: InterfaceString, _ interpretation: InterpretationString) -> String {
        interpretations ? interpretation.text(language) : text(dream)
    }

    private func text(_ string: InterfaceString) -> String { string.text(in: language) }
}
