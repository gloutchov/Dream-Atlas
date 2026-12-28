import SwiftUI

struct CorrelationCanvas: View {
    let graph: CorrelationSpatialGraph
    let selectedTag: String?
    @Binding var yaw: Double
    @Binding var pitch: Double
    @Binding var zoom: Double
    let select: (CorrelationSpatialGraph.NodeID) -> Void

    @GestureState private var rotation = CGSize.zero
    @GestureState private var magnification = 1.0

    var body: some View {
        GeometryReader { geometry in
            let projection = graph.project(size: geometry.size, yaw: yaw + rotation.width * 0.012,
                                           pitch: pitch + rotation.height * 0.012,
                                           zoom: Self.clampedZoom(zoom * magnification))
            Canvas { context, size in
                draw(projection, in: context, size: size)
            }
            .background(.primary.opacity(0.035), in: RoundedRectangle(cornerRadius: 12))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 7)
                .updating($rotation) { value, state, _ in state = value.translation }
                .onEnded { value in
                    yaw += value.translation.width * 0.012
                    pitch += value.translation.height * 0.012
                })
            .simultaneousGesture(MagnifyGesture()
                .updating($magnification) { value, state, _ in state = value.magnification }
                .onEnded { value in zoom = Self.clampedZoom(zoom * value.magnification) })
            .simultaneousGesture(SpatialTapGesture().onEnded { tap in
                if let hit = projection.reversed().first(where: {
                    hypot($0.point.x - tap.location.x, $0.point.y - tap.location.y) <= max(12, $0.radius + 3)
                }) { select(hit.node.id) }
            })
        }
        .accessibilityHidden(true)
    }

    private static func clampedZoom(_ zoom: Double) -> Double { min(max(zoom, 0.6), 2.2) }

    private func draw(_ nodes: [CorrelationSpatialGraph.Projection], in context: GraphicsContext, size: CGSize) {
        let projected = Dictionary(uniqueKeysWithValues: nodes.map { ($0.node.id, $0) })
        let highlight = Color.accentColor
        for connection in graph.connections {
            guard let from = projected[.dream(connection.dream)], let to = projected[.tag(connection.tag)] else { continue }
            let active = connection.tag == selectedTag
            let origin = connection.dream == graph.center
            var line = Path()
            line.move(to: from.point)
            line.addLine(to: to.point)
            context.stroke(line, with: .color(active || origin ? highlight.opacity(active ? 0.76 : 0.44) : .secondary.opacity(0.22)),
                           lineWidth: active || origin ? 1.25 : 0.65)
        }
        for item in nodes {
            let fill: Color
            switch item.node.id {
            case let .dream(id) where id == graph.center: fill = highlight
            case .dream: fill = .primary.opacity(0.68 + item.depth * 0.14)
            case let .tag(name): fill = highlight.opacity(name == selectedTag ? 1 : 0.72)
            }
            let dot = CGRect(x: item.point.x - item.radius, y: item.point.y - item.radius,
                             width: item.radius * 2, height: item.radius * 2)
            context.fill(Path(ellipseIn: dot), with: .color(fill))
        }

        let centerID = graph.center.map(CorrelationSpatialGraph.NodeID.dream)
        let selectedTagID = selectedTag.map(CorrelationSpatialGraph.NodeID.tag)
        let markers = nodes.map { item in
            CGRect(x: item.point.x - item.radius, y: item.point.y - item.radius,
                   width: item.radius * 2, height: item.radius * 2)
        }
        // Keep label collision checks bounded while drawing every node and edge.
        let tags = nodes.reversed().lazy.filter {
            if case .tag = $0.node.id { return $0.node.id != selectedTagID }
            return false
        }.prefix(CorrelationSpatialGraph.tagLimit)
        let dreams = nodes.reversed().lazy.filter {
            if case .dream = $0.node.id { return $0.node.id != centerID }
            return false
        }.prefix(CorrelationSpatialGraph.dreamLimit)
        var occupied = markers
        let featured = [centerID, selectedTagID].compactMap { $0.flatMap { projected[$0] } }
        let labels = featured + Array(tags) + Array(dreams)
        let bounds = CGRect(origin: .zero, size: size)
        for item in labels {
            let center = item.node.id == centerID
            let shortLabel = String(item.node.label.prefix(30)) + (item.node.label.count > 30 ? "…" : "")
            let text = context.resolve(Text(shortLabel).font(center ? .caption.bold() : .caption2)
                .foregroundStyle(center ? .primary : .secondary))
            let measured = text.measure(in: size)
            let left = item.point.x - measured.width / 2
            let offsets = [item.radius + 5, -item.radius - measured.height - 5]
            let frames = offsets.map { offset in
                CGRect(x: left, y: item.point.y + offset,
                       width: measured.width, height: measured.height).insetBy(dx: -3, dy: -2)
            }
            guard let frame = frames.first(where: { frame in
                bounds.contains(frame) && !occupied.contains { $0.intersects(frame) }
            }) else { continue }
            context.draw(text, at: CGPoint(x: frame.midX, y: frame.midY))
            occupied.append(frame)
        }
    }
}
