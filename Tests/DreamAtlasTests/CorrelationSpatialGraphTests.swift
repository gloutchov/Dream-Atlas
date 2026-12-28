@testable import DreamAtlas
import DreamAtlasCore
import Foundation
import Testing

@Test func projectsDepthAndKeepsTheCenteredDreamStable() throws {
    let center = UUID()
    let linked = UUID()
    let scene = CorrelationSpatialGraph(center: (center, "Synthetic hub"), tags: ["city", "moon"],
                                        dreams: [(linked, "Linked dream", ["city", "moon"])])
    let size = CGSize(width: 720, height: 480)
    let initial = scene.project(size: size, yaw: 0, pitch: 0, zoom: 1)
    let rotated = scene.project(size: size, yaw: .pi / 4, pitch: .pi / 5, zoom: 1)
    let enlarged = scene.project(size: size, yaw: 0, pitch: 0, zoom: 2)
    let centerPoint = CGPoint(x: 360, y: 240)
    #expect(initial.first { $0.node.id == .dream(center) }?.point == centerPoint)
    #expect(rotated.first { $0.node.id == .dream(center) }?.point == centerPoint)
    let initialTag = try #require(initial.first { $0.node.id == .tag("city") })
    let rotatedTag = try #require(rotated.first { $0.node.id == .tag("city") })
    let enlargedTag = try #require(enlarged.first { $0.node.id == .tag("city") })
    #expect(initialTag.depth != rotatedTag.depth)
    #expect(initialTag.point != rotatedTag.point)
    #expect(abs(enlargedTag.point.x - centerPoint.x) > abs(initialTag.point.x - centerPoint.x))
    #expect(scene.connections.filter { $0.dream == linked }.map(\.tag) == ["city", "moon"])
}

@Test func projectsAnIsolatedDreamWithoutConnections() {
    let center = UUID()
    let scene = CorrelationSpatialGraph(center: (center, "Isolated dream"), tags: [], dreams: [])
    let projected = scene.project(size: CGSize(width: 200, height: 180), yaw: 1, pitch: 2, zoom: 2)
    #expect(projected.count == 1)
    #expect(projected.first?.point == CGPoint(x: 100, y: 90))
    #expect(scene.connections.isEmpty)
}

@Test func fullMapIncludesDisconnectedGroupsAndIsolatedDreamsPastNeighborhoodLimits() {
    let sharedTagCount = CorrelationSpatialGraph.tagLimit + 1
    let groups = (0..<sharedTagCount).map { index in
        (0..<3).map { member in
            DreamSummary(id: UUID(), title: "Group \(index), dream \(member)", date: Date(),
                         body: "#group_\(index)", tagEdits: .init())
        }
    }
    let isolated = DreamSummary(id: UUID(), title: "Isolated dream", date: Date(), body: "#unique", tagEdits: .init())
    let entries = groups.flatMap { $0 } + [isolated]
    let graph = CorrelationGraph(entries: entries + [isolated])
    let dreams = graph.dreams(withTag: nil)
    let scene = CorrelationSpatialGraph(tags: graph.sharedTags.map(\.name),
                                        dreams: dreams.map { ($0.id, $0.title, $0.tags) })

    #expect(scene.center == nil)
    #expect(dreams.map(\.id) == entries.map(\.id))
    #expect(scene.nodes.count == entries.count + sharedTagCount)
    #expect(scene.nodes.contains { $0.id == .dream(isolated.id) })
    #expect(scene.connections.count == entries.count - 1)
    #expect(scene.connections.allSatisfy { $0.dream != isolated.id })
    #expect(graph.dreams(withTag: "group_24").map(\.id) == groups[24].map(\.id))
}
