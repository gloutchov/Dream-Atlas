// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DreamAtlas",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "DreamAtlas", targets: ["DreamAtlas"])],
    targets: [
        .target(name: "DreamAtlasCore"),
        .target(name: "DreamAtlasStorage", dependencies: ["DreamAtlasCore"]),
        .target(name: "DreamAtlasDocument", dependencies: ["DreamAtlasCore"]),
        .executableTarget(name: "DreamAtlas", dependencies: ["DreamAtlasCore", "DreamAtlasStorage", "DreamAtlasDocument"]),
        .testTarget(name: "DreamAtlasCoreTests", dependencies: ["DreamAtlasCore"]),
        .testTarget(name: "DreamAtlasStorageTests", dependencies: ["DreamAtlasCore", "DreamAtlasStorage"]),
        .testTarget(name: "DreamAtlasDocumentTests", dependencies: ["DreamAtlasCore", "DreamAtlasDocument"])
    ]
)
