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
    let center: UUID?

    init(center: (id: UUID, title: String)? = nil, tags: [String],
         dreams: [(id: UUID, title: String, tags: Set<String>)]) {
        self.center = center?.id
        var nodes: [Node] = []
        var connections: [Connection] = []
        if let center {
            nodes.append(Node(id: .dream(center.id), label: center.title, position: .zero))
            connections = tags.map { Connection(dream: center.id, tag: $0) }
        }
        let tagNodes = tags.enumerated().map { index, name in
            Node(id: .tag(name), label: "#" + name, position: Self.spherePoint(index, count: tags.count) * 0.53)
        }
        nodes.append(contentsOf: tagNodes)
        let tagPositions = Dictionary(uniqueKeysWithValues: zip(tags, tagNodes.map(\.position)))
        let visibleTags = Set(tags)
        for (index, dream) in dreams.enumerated() {
            let direction = Self.spherePoint(index, count: dreams.count)
            let names = dream.tags.intersection(visibleTags).sorted()
            let sum = names.compactMap { tagPositions[$0] }.reduce(SIMD3<Double>.zero, +)
            let anchor = sum / Double(max(names.count, 1))
            nodes.append(Node(id: .dream(dream.id), label: dream.title, position: direction * 0.77 + anchor * 0.52))
            connections.append(contentsOf: names.map { Connection(dream: dream.id, tag: $0) })
        }
        self.nodes = nodes
        self.connections = connections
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
            case let .dream(id) where id == center: baseRadius = 11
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
