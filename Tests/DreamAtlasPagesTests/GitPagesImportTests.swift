import DreamAtlasCore
@testable import DreamAtlasPages
import Foundation
import Testing

@Test(arguments: [
    "https://github.com/example-owner/Journals.git",
    "git@github.com:example-owner/Journals.git",
    "ssh://git@github.com/example-owner/Journals.git"
])
func importsGitHubOrigin(remote: String) {
    let config = """
    [remote "upstream"]
        url = https://github.com/elsewhere/another-repo
    [remote "origin"]
        url = "\(remote)" # saved clone
        fetch = +refs/heads/*:refs/remotes/origin/*
    """
    #expect(GitPagesImport.repository(inConfig: config) ==
            PagesRepository(owner: "example-owner", repository: "Journals"))
}

@Test(arguments: [
    "https://fixture@github.com/example-owner/Journals.git",
    "https://github.com.example.net/example-owner/Journals",
    "https://github.com/example-owner/a%2fb",
    "https://github.com/example-owner/Dream-Atlas",
    "https://github.com/example-owner/example-owner.github.io",
    "git@github.com:example-owner/Journals/extra",
    "file:///example-owner/Journals",
    "https://github.com/example-owner/Journals\nurl = https://github.com/example-owner/Another"
])
func rejectsUnsupportedOrAmbiguousOrigins(remote: String) {
    #expect(GitPagesImport.repository(inConfig: "[remote \"origin\"]\nurl = \(remote)") == nil)
}

@Test func importsOnlyARegularConfigInTheSelectedClone() throws {
    let manager = FileManager.default
    let folder = manager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let git = folder.appendingPathComponent(".git")
    let config = git.appendingPathComponent("config")
    let elsewhere = folder.appendingPathComponent("other-config")
    try manager.createDirectory(at: git, withIntermediateDirectories: true)
    defer { try? manager.removeItem(at: folder) }

    let text = "[remote \"origin\"]\nurl = https://github.com/example-owner/Journals"
    try text.write(to: config, atomically: true, encoding: .utf8)
    #expect(GitPagesImport.repository(in: folder)?.name == "example-owner/Journals")

    try String(repeating: "x", count: 70_000).write(to: config, atomically: true, encoding: .utf8)
    #expect(GitPagesImport.repository(in: folder) == nil)

    try text.write(to: elsewhere, atomically: true, encoding: .utf8)
    try manager.removeItem(at: config)
    try manager.createSymbolicLink(at: config, withDestinationURL: elsewhere)
    #expect(GitPagesImport.repository(in: folder) == nil)
}
