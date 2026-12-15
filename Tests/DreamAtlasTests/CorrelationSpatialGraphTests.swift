@testable import DreamAtlas
import Foundation
import Testing

@Test func projectsDepthAndKeepsTheCenteredDreamStable() throws {
    let center = UUID()
    let linked = UUID()
    let scene = CorrelationSpatialGraph(center: center, title: "Synthetic hub", tags: ["city", "moon"],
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
    let scene = CorrelationSpatialGraph(center: center, title: "Isolated dream", tags: [], dreams: [])
    let projected = scene.project(size: CGSize(width: 200, height: 180), yaw: 1, pitch: 2, zoom: 2)
    #expect(projected.count == 1)
    #expect(projected.first?.point == CGPoint(x: 100, y: 90))
    #expect(scene.connections.isEmpty)
}
