// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DreamAtlas",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "DreamAtlas", targets: ["DreamAtlas"])],
    targets: [
        .target(name: "DreamAtlasBranding", path: "assets", exclude: ["DreamAtlas.icns"],
                resources: [.copy("Dream Atlas.png")]),
        .target(name: "DreamAtlasCore"),
        .target(name: "DreamAtlasStorage", dependencies: ["DreamAtlasCore"]),
        .target(name: "DreamAtlasDocument", dependencies: ["DreamAtlasCore"]),
        .target(name: "DreamAtlasWebP", path: "ThirdParty/libwebp", exclude: ["COPYING", "PATENTS", "README.md"],
                cSettings: [.headerSearchPath(".")]),
        .target(name: "DreamAtlasBlog", dependencies: ["DreamAtlasCore", "DreamAtlasBranding", "DreamAtlasWebP"]),
        .target(name: "DreamAtlasPages", dependencies: ["DreamAtlasCore", "DreamAtlasBlog"]),
        .target(name: "DreamAtlasWiki", dependencies: ["DreamAtlasCore"]),
        .target(name: "DreamAtlasAI", dependencies: ["DreamAtlasCore", "DreamAtlasWiki"]),
        .executableTarget(name: "DreamAtlas", dependencies: [
            "DreamAtlasCore", "DreamAtlasStorage", "DreamAtlasDocument", "DreamAtlasBlog", "DreamAtlasBranding",
            "DreamAtlasPages", "DreamAtlasAI", "DreamAtlasWiki"
        ]),
        .testTarget(name: "DreamAtlasTests", dependencies: [
            "DreamAtlas", "DreamAtlasBlog", "DreamAtlasCore", "DreamAtlasAI", "DreamAtlasWiki",
            "DreamAtlasDocument", "DreamAtlasStorage"
        ]),
        .testTarget(name: "DreamAtlasCoreTests", dependencies: ["DreamAtlasCore"]),
        .testTarget(name: "DreamAtlasStorageTests", dependencies: ["DreamAtlasCore", "DreamAtlasStorage"]),
        .testTarget(name: "DreamAtlasDocumentTests", dependencies: ["DreamAtlasCore", "DreamAtlasDocument"]),
        .testTarget(name: "DreamAtlasBlogTests", dependencies: ["DreamAtlasCore", "DreamAtlasBlog"]),
        .testTarget(name: "DreamAtlasAITests", dependencies: ["DreamAtlasCore", "DreamAtlasAI", "DreamAtlasWiki"]),
        .testTarget(name: "DreamAtlasWikiTests", dependencies: ["DreamAtlasCore", "DreamAtlasWiki"]),
        .testTarget(name: "DreamAtlasPagesTests", dependencies: ["DreamAtlasCore", "DreamAtlasBlog", "DreamAtlasPages"])
    ]
)
