import Foundation
import simd

struct CorrelationSpatialGraph {
    enum NodeID: Hashable {
        case dream(UUID)
        case tag(String)
    }

    struct Node: Identifiable {
        let id: NodeID
        let label: String
        let position: SIMD3<Double>
    }

    struct Connection {
        let dream: UUID
        let tag: String
    }

    struct Projection {
        let node: Node
        let point: CGPoint
        let depth: Double
        let radius: Double
    }

    static let tagLimit = 24
    static let dreamLimit = 60
    private static let goldenAngle = Double.pi * (3 - sqrt(5))

    let nodes: [Node]
    let connections: [Connection]
    let center: UUID

    init(center: UUID, title: String, tags: [String], dreams: [(id: UUID, title: String, tags: Set<String>)]) {
        self.center = center
        let tagPositions = tags.enumerated().map { index, _ in
            Self.spherePoint(index, count: tags.count) * 0.53
        }
        let visibleTags = Set(tags)
        nodes = [Node(id: .dream(center), label: title, position: .zero)]
            + zip(tags, tagPositions).map { name, position in
                Node(id: .tag(name), label: "#" + name, position: position)
            }
            + dreams.enumerated().map { index, dream in
                let direction = Self.spherePoint(index, count: dreams.count)
                let anchors = tags.indices.filter { dream.tags.contains(tags[$0]) }
                let sum = anchors.reduce(SIMD3<Double>.zero) { $0 + tagPositions[$1] }
                let anchor = sum / Double(max(anchors.count, 1))
                return Node(id: .dream(dream.id), label: dream.title, position: direction * 0.77 + anchor * 0.52)
            }
        connections = tags.map { Connection(dream: center, tag: $0) }
            + dreams.flatMap { dream in
                dream.tags.intersection(visibleTags).sorted().map { Connection(dream: dream.id, tag: $0) }
            }
    }

    private static func spherePoint(_ index: Int, count: Int) -> SIMD3<Double> {
        let height = 1 - 2 * (Double(index) + 0.5) / Double(count)
        let radius = sqrt(max(1 - height * height, 0))
        let angle = Double(index) * goldenAngle + .pi / 4
        return SIMD3(cos(angle) * radius, height, sin(angle) * radius)
    }

    func project(size: CGSize, yaw: Double, pitch: Double, zoom: Double) -> [Projection] {
        let cosYaw = cos(yaw), sinYaw = sin(yaw)
        let cosPitch = cos(pitch), sinPitch = sin(pitch)
        let scale = min(size.width, size.height) * 0.40 * zoom
        return nodes.map { node in
            let p = node.position
            let x = p.x * cosYaw + p.z * sinYaw
            let z = p.z * cosYaw - p.x * sinYaw
            let y = p.y * cosPitch - z * sinPitch
            let depth = p.y * sinPitch + z * cosPitch
            let perspective = 3.6 / (3.6 - depth)
            let baseRadius: Double
            switch node.id {
            case .dream(center): baseRadius = 11
            case .dream: baseRadius = 5
            case .tag: baseRadius = 7
            }
            return Projection(node: node, point: CGPoint(x: size.width / 2 + x * scale * perspective,
                                                         y: size.height / 2 - y * scale * perspective),
                              depth: depth, radius: baseRadius * perspective)
        }
        .sorted { $0.depth < $1.depth }
    }
}
