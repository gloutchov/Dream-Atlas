// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DreamAtlas",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "DreamAtlas", targets: ["DreamAtlas"])],
    targets: [
        .target(name: "DreamAtlasCore"),
        .executableTarget(name: "DreamAtlas", dependencies: ["DreamAtlasCore"]),
        .testTarget(name: "DreamAtlasCoreTests", dependencies: ["DreamAtlasCore"])
    ]
)
