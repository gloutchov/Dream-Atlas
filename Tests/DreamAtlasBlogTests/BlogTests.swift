@testable import DreamAtlasBlog
import CryptoKit
import DreamAtlasCore
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

@Test func rendersOnlySelectedSavedContentAsRelativePages() throws {
    let image = DreamImage(data: try picture(.png), caption: "selected & visible")
    let note = StoryNote(text: "Note < detail")
    var style = StoryStyle()
    style.quote = true
    style.bold = true
    style.italic = true
    style.underline = true
    style.alignment = .center
    style.baseline = .superscript
    style.fontSize = 24
    style.link = "https://example.test/?x=1&y=2"
    var invalidLink = StoryStyle()
    invalidLink.baseline = .subscriptText
    invalidLink.link = "file:///synthetic-private-reference"
    let story = StoryDocument(runs: [
        .text("«A < B & C»", style), .note(note),
        .text("\nBefore", StoryStyle()), .image(image.id),
        .text("After", invalidLink)
    ])
    var tags = DreamTagEdits()
    try tags.add("local_tag", in: "", limit: 3)
    let dream = DreamDraft(title: "Città & «Luna»", tagEdits: tags,
                           images: [image], richStory: story)
    let entry = DreamEntry(id: UUID(), dream: dream, revision: 1024)
    let site = try render(title: #"Diario < "notturno""#,
                                       posts: [BlogPost(saved: entry)],
                                       language: .italian, limits: .defaults)
    let logoPath = try #require(site.logoPath)
    let stylePath = try #require(site.files.first { $0.value.format == .css }?.key)
    let styleFile = try #require(site.files[stylePath])
    #expect(styleFile.byteCount <= 12_000)
    #expect(Set(site.files.keys) == [
        "index.html", "posts/citta-luna.html", "assets/citta-luna-1.webp", "assets/citta-luna-1-small.webp", logoPath, stylePath
    ])

    let home = try html(site, at: "index.html")
    let post = try html(site, at: "posts/citta-luna.html")
    #expect(!home.contains("class=\"site-link\"") && !post.contains("class=\"site-link\""))
    #expect(home.contains("<link rel=\"icon\" type=\"image/png\" href=\"\(logoPath)\">"))
    #expect(post.contains("<link rel=\"icon\" type=\"image/png\" href=\"../\(logoPath)\">"))
    let logo = try #require(site.files[logoPath])
    #expect(logo.format.mimeType == "image/png")
    #expect(home.contains("<html lang=\"it\">"))
    #expect(home.contains("<h1>Diario &lt; &quot;notturno&quot;</h1>"))
    #expect(home.contains("href=\"posts/citta-luna.html\""))
    #expect(home.contains("src=\"assets/citta-luna-1.webp\""))
    #expect(home.contains("href=\"\(stylePath)\""))
    #expect(post.contains("href=\"../index.html\""))
    #expect(post.contains("src=\"../assets/citta-luna-1.webp\""))
    #expect(post.contains("<blockquote><p class=\"align-center\">"))
    #expect(post.contains("<strong>«A &lt; B &amp; C»</strong>"))
    #expect(post.contains("<u><em><strong>"))
    #expect(post.contains("<sup>") && post.contains("<sub>After</sub>"))
    #expect(post.contains("font-size:24pt"))
    #expect(post.contains("href=\"https://example.test/?x=1&amp;y=2\" rel=\"noopener noreferrer\""))
    #expect(post.contains("href=\"#note-1\"") && post.contains("href=\"#note-ref-1\""))
    #expect(post.contains("Note &lt; detail"))
    #expect(post.contains("<figcaption>selected &amp; visible</figcaption>"))
    #expect(post.contains("script-src 'none'"))
    #expect(!post.contains("synthetic-private-reference"))
    for privateValue in ["local_tag", entry.id.uuidString, note.id.uuidString, image.id.uuidString] {
        #expect(!home.contains(privateValue) && !post.contains(privateValue))
    }
    let before = try #require(post.range(of: "Before"))
    let figure = try #require(post.range(of: "<figure>"))
    let after = try #require(post.range(of: "After"))
    #expect(before.upperBound < figure.lowerBound && figure.upperBound < after.lowerBound)
}

@Test(arguments: ["http://example.test/", "file:///tmp/site", "javascript:alert(1)",
                  "https://user:password@example.test/", "https:///page", "https://example.test/some path"])
func rejectsInvalidMainWebsiteURLs(_ address: String) {
    #expect(throws: BlogError.invalidSiteURL) {
        try BlogRenderer(title: "Review", language: .english, limits: .defaults, siteURL: address)
    }
}

@Test func displaysRecognizedHashtagsAsWordsInPreviewAndExport() throws {
    var bold = StoryStyle()
    bold.bold = true
    var link = StoryStyle()
    link.link = "https://example.test/guida#ancora"
    let note = StoryNote(text: "Richiamo letterale #nota")
    let tooLong = "#" + String(repeating: "a", count: 49)
    let story = StoryDocument(runs: [
        .text("🌙 Una #", StoryStyle()), .text("Citta\u{0300}", bold),
        .text(" e #月_2. Vedi ", StoryStyle()), .text("#Guida", link),
        .text(". Canti", StoryStyle()), .text("#letterale", bold),
        .text(" ##titolo #️⃣ \(tooLong)", StoryStyle()), .note(note)
    ])
    let draft = try DreamDraft(title: "Città di notte", richStory: story).validated(limits: .defaults)
    let entry = DreamEntry(id: UUID(), dream: draft, revision: 1)
    let post = BlogPost(saved: entry)
    let site = try render(title: "Diario", posts: [post], language: .italian, limits: .defaults)

    let homePath = BlogSite.homePath
    let articlePath = "posts/citta-di-notte.html"
    let home = try html(site, at: homePath)
    let article = try html(site, at: articlePath)
    #expect(home.contains("🌙 Una Città e 月_2. Vedi Guida. Canti#letterale ##titolo #️⃣"))
    #expect(article.contains("🌙 Una <strong>Città</strong> e 月_2."))
    #expect(article.contains("href=\"https://example.test/guida#ancora\" rel=\"noopener noreferrer\">Guida</a>"))
    #expect(article.contains("Canti<strong>#letterale</strong> ##titolo #️⃣ \(tooLong)"))
    #expect(article.contains("Richiamo letterale #nota"))
    #expect(article.contains("href=\"#note-1\""))

    let parent = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: parent) }
    let exported = try BlogExporter.write(site, inside: parent)
    for (path, expected) in [(homePath, home), (articlePath, article)] {
        let url = try #require(URL(string: "dream-atlas-blog://edition/\(path)"))
        let preview = try #require(site.previewFile(at: url))
        #expect(String(decoding: try preview.read(), as: UTF8.self) == expected)
        #expect(try String(contentsOf: exported.appendingPathComponent(path), encoding: .utf8) == expected)
    }
    #expect(entry.dream.story == story)
    #expect(entry.summary.matches("#città", locale: Locale(identifier: "it_IT")))
}

@Test func localizesDatesAndHandlesCollidingSlugsAndLegacyStories() throws {
    let date = try #require(DreamDay.calendar.date(from: DateComponents(year: 2026, month: 12, day: 5)))
    let photo = DreamImage(data: try picture(.png), caption: "Legacy caption")
    let posts = ["Luna", "Luna 2", "Lunà", "🌙"].enumerated().map { index, title in
        let dream = DreamDraft(title: title, date: date, body: "Legacy text", images: index == 0 ? [photo] : [])
        return BlogPost(saved: DreamEntry(id: UUID(), dream: dream, revision: 1))
    }
    let site = try render(title: "🌙", posts: posts, language: .english, limits: .defaults)
    let logoPath = try #require(site.logoPath)
    let stylePath = try #require(site.files.first { $0.value.format == .css }?.key)
    #expect(Set(site.files.keys) == ["index.html", stylePath, "posts/luna.html", "posts/luna-2.html",
                                    "posts/luna-3.html", "posts/dream.html", "assets/luna-1.webp", "assets/luna-1-small.webp", logoPath])
    #expect(site.folderName == "dream-atlas-blog")
    let post = try html(site, at: "posts/dream.html")
    #expect(post.contains("<html lang=\"en\">"))
    #expect(post.contains("<time datetime=\"2026-12-05\">December 5, 2026</time>"))
    #expect(post.contains("Legacy text"))
    let illustratedPost = try html(site, at: "posts/luna.html")
    #expect(illustratedPost.contains("<figcaption>Legacy caption</figcaption>"))
}

@Test func usesTheBundledLogoAndFeaturesTheNewestStoryBeforeTheOtherCards() throws {
    let date = try #require(DreamDay.calendar.date(from: DateComponents(year: 2026, month: 12, day: 5)))
    let old = DreamDraft(title: "Oldest", date: date.addingTimeInterval(-172_800), body: "Older sample")
    let newest = DreamDraft(title: "Newest", date: date, body: "The most recent sample")
    let photo = DreamImage(data: try picture(.png), caption: "Visible")
    let older = DreamDraft(title: "Older", date: date.addingTimeInterval(-86_400), body: "Another sample", images: [photo])
    let posts = [old, newest, older].map {
        BlogPost(saved: DreamEntry(id: UUID(), dream: $0, revision: 1))
    }

    let site = try render(title: "Reading room", posts: posts, language: .english, limits: .defaults)
    let home = try html(site, at: "index.html")
    let logoPath = try #require(site.logoPath)
    let logo = try #require(site.files[logoPath])
    let logoData = try logo.read()
    #expect(logo.format == .png)
    let fingerprint = SHA256.hash(data: logoData).prefix(8).map { String(format: "%02x", $0) }.joined()
    #expect(logoPath == "assets/dream-atlas-logo-\(fingerprint).png")
    let source = try #require(CGImageSourceCreateWithData(logoData as CFData, nil))
    let pixels = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    #expect(pixels.width == 510 && pixels.height == 523)
    let logoTag = try #require(home.range(of: "<img class=\"masthead-logo\" src=\"\(logoPath)\" alt=\"\">"))
    let title = try #require(home.range(of: "<h1>Reading room</h1>"))
    #expect(logoTag.lowerBound < title.lowerBound)
    let featured = try #require(home.range(of: "<article class=\"card featured\">"))
    let newestLink = try #require(home.range(of: "href=\"posts/newest.html\""))
    let list = try #require(home.range(of: "<ul class=\"post-list\""))
    let olderLink = try #require(home.range(of: "href=\"posts/older.html\""))
    let oldestLink = try #require(home.range(of: "href=\"posts/oldest.html\""))
    #expect(featured.lowerBound < newestLink.lowerBound && newestLink.lowerBound < list.lowerBound)
    #expect(list.lowerBound < olderLink.lowerBound && olderLink.lowerBound < oldestLink.lowerBound)
    #expect(home.components(separatedBy: "class=\"card-media\"").count == 4)
    #expect(home.components(separatedBy: "class=\"cover\"").count == 2)
    #expect(home.contains("src=\"assets/older-1.webp\""))
}

@Test(arguments: [
    (InterfaceLanguage.italian, "1 racconto", "2 racconti", "Altri racconti"),
    (InterfaceLanguage.english, "1 story", "2 stories", "More stories"),
])
func countsOnlyEditionStoriesIncludingTheFeaturedStory(
    language: InterfaceLanguage, singular: String, plural: String, otherStories: String
) throws {
    let drafts = ["First", "Second", "Excluded"].map {
        DreamDraft(title: $0, date: Date(), body: "Synthetic story")
    }
    let posts = drafts.map { BlogPost(saved: DreamEntry(id: UUID(), dream: $0, revision: 1)) }

    for (count, label) in [(1, singular), (2, plural)] {
        let site = try render(title: "Review", posts: Array(posts.prefix(count)), language: language, limits: .defaults)
        let home = try html(site, at: "index.html")
        #expect(home.contains("<p class=\"post-count\">\(label)</p>"))
        #expect(home.components(separatedBy: "class=\"post-count\"").count == 2)
        #expect(home.contains("class=\"card featured\""))
        #expect(home.contains("<h2 id=\"story-index-title\">\(otherStories)</h2>") == (count > 1))
        #expect(!home.contains("Excluded"))
    }
}

@Test func storyFiguresWrapOnTheChosenSideAndKeepCaptions() throws {
    let right = DreamImage(data: try picture(.png), caption: "Didascalia & foto")
    let left = DreamImage(data: try picture(.png))
    let runs: [StoryRun] = [
        .image(right.id), .text("\nAccanto alla prima foto", StoryStyle()),
        .image(left.id), .text("\nAccanto alla seconda foto", StoryStyle())
    ]
    let draft = DreamDraft(title: "Foto affiancate", images: [right, left],
                           richStory: StoryDocument(runs: runs, imagePlacements: [right.id: .right, left.id: .left]))
    let story = BlogPost(saved: DreamEntry(id: UUID(), dream: draft, revision: 1))
    let site = try render(title: "Dream Atlas", posts: [story], language: .italian, limits: .defaults)
    let article = try html(site, at: "posts/foto-affiancate.html")
    #expect(article.contains("<figure class=\"figure-right\"><img"))
    #expect(article.contains("<figure class=\"figure-left\"><img"))
    #expect(article.contains("<figcaption>Didascalia &amp; foto</figcaption>"))
    #expect(!article.contains("class=\"blank\""))
}

@Test(arguments: [UTType.jpeg, .png])
func selectedImagesAreReencodedWithoutOriginalMetadata(type: UTType) throws {
    let original = try picture(type)
    let image = DreamImage(data: original)
    let site = try renderSample(images: [image])
    let file = try #require(site.files["assets/synthetic-1.webp"])
    let output = try file.read()
    #expect(file.format.mimeType == "image/webp")
    let article = try html(site, at: "posts/synthetic.html")
    #expect(article.contains("srcset=\"../assets/synthetic-1-small.webp 720w, ../assets/synthetic-1.webp 1600w\""))
    let source = try #require(CGImageSourceCreateWithData(output as CFData, nil))
    let properties = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
    let pixels = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    #expect(output != original)
    #expect(pixels.width == 1600 && pixels.height == 320)
    #expect(properties[kCGImagePropertyGPSDictionary] == nil)
    #expect(output.range(of: Data("synthetic-private-image-comment".utf8)) == nil)
}

@Test func rejectsInvalidTitlesAndImages() throws {
    let post = BlogPost(saved: DreamEntry(id: UUID(), dream: DreamDraft(title: "Dream"), revision: 1))
    #expect(throws: BlogError.noPosts) {
        try render(title: "Blog", posts: [], language: .english, limits: .defaults)
    }
    for title in [" \n", String(repeating: "x", count: BlogRenderer.titleLimit + 1)] {
        #expect(throws: BlogError.invalidTitle) {
            try render(title: title, posts: [post], language: .english, limits: .defaults)
        }
    }
    let image = DreamImage(data: Data("Unreadable".utf8))
    #expect(throws: BlogError.invalidImage) { try renderSample(images: [image]) }
}

@Test func keepsImageOrientationAndTranslucencyInWebP() throws {
    let photo = try picture(.png, orientation: 6, opacity: 0.5)
    let site = try renderSample(images: [DreamImage(data: photo, caption: "Translucent sample")])
    let file = try #require(site.files["assets/synthetic-1.webp"])
    let source = try #require(CGImageSourceCreateWithData(try file.read() as CFData, nil))
    let frame = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    #expect(frame.width == 320 && frame.height == 1600)
    let sample = try #require(frame.cropping(to: CGRect(x: 160, y: 800, width: 1, height: 1)))
    let bitmap = try #require(CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                       space: CGColorSpaceCreateDeviceRGB(),
                                       bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                                           | CGBitmapInfo.byteOrder32Big.rawValue))
    bitmap.draw(sample, in: CGRect(x: 0, y: 0, width: 1, height: 1))
    let rgba = try #require(bitmap.data).assumingMemoryBound(to: UInt8.self)
    #expect((126...129).contains(Int(rgba[3])))
    #expect((55...75).contains(Int(rgba[2])))
    #expect(try html(site, at: "posts/synthetic.html").contains("<figcaption>Translucent sample</figcaption>"))
}

@Test func cleansUpAnInterruptedWorkspaceAndReportsInsufficientSpace() async throws {
    let manager = FileManager.default
    let parent = manager.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    try manager.createDirectory(at: parent, withIntermediateDirectories: false)
    defer { try? manager.removeItem(at: parent) }
    #expect(!BlogWorkspace.hasSpace(available: 100, writing: 51, reserve: 50))
    #expect(BlogWorkspace.hasSpace(available: 100, writing: 50, reserve: 50))
    #expect(throws: BlogError.insufficientSpace) { try BlogWorkspace.checkSpace(at: parent, writing: .max, reserve: 0) }

    let operation = Task { @Sendable in
        let manager = FileManager.default
        var renderer = try BlogRenderer(title: "Temporary", language: .english, limits: .defaults, workspaceParent: parent)
        let directories = try manager.contentsOfDirectory(at: parent, includingPropertiesForKeys: nil)
        let workspace = try #require(directories.first)
        #expect(directories.count == 1)
        let attributes = try manager.attributesOfItem(atPath: workspace.path)
        #expect(attributes[.posixPermissions] as? Int == 0o700)
        withUnsafeCurrentTask { $0?.cancel() }
        let post = BlogPost(saved: DreamEntry(id: UUID(), dream: DreamDraft(title: "Cancelled"), revision: 1))
        try renderer.append(post)
    }
    do {
        try await operation.value
        Issue.record("Expected the generation to be cancelled")
    } catch is CancellationError {}
    #expect(try manager.contentsOfDirectory(atPath: parent.path).isEmpty)
}

@Test func previewServesOnlyExactKnownLocalFilesAndAllowsNoteFragments() throws {
    let site = try renderSample()
    let stylePath = try #require(site.files.first { $0.value.format == .css }?.key)
    for path in ["index.html", "posts/synthetic.html#note-1", stylePath] {
        let url = try #require(URL(string: "dream-atlas-blog://edition/\(path)"))
        #expect(site.previewFile(at: url) != nil)
    }
    for address in ["file:///index.html", "https://edition/index.html", "dream-atlas-blog://elsewhere/index.html",
                    "dream-atlas-blog://edition:5000/index.html", "dream-atlas-blog://abc@edition/index.html",
                    "dream-atlas-blog://edition/%69ndex.html", "dream-atlas-blog://edition/index.html?new=1",
                    "dream-atlas-blog://edition/posts/%2E%2E/index.html", "dream-atlas-blog://edition/other.html"] {
        let url = try #require(URL(string: address))
        #expect(site.previewFile(at: url) == nil)
    }
}

@Test func exportsCompleteCopyAndPreservesAnExistingFolderAndSymlink() throws {
    let manager = FileManager.default
    let parent = manager.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    try manager.createDirectory(at: parent, withIntermediateDirectories: false)
    defer { try? manager.removeItem(at: parent) }
    let site = try renderSample()
    let occupied = parent.appendingPathComponent(site.folderName, isDirectory: true)
    try manager.createDirectory(at: occupied, withIntermediateDirectories: false)
    let original = occupied.appendingPathComponent("index.html")
    try Data("existing".utf8).write(to: original)
    let link = parent.appendingPathComponent(site.folderName + "-2")
    try manager.createSymbolicLink(at: link, withDestinationURL: occupied)
    let folder = try BlogExporter.write(site, inside: parent)
    #expect(folder.lastPathComponent == "review-blog-3")
    #expect(try String(contentsOf: original, encoding: .utf8) == "existing")
    #expect(try manager.destinationOfSymbolicLink(atPath: link.path) == occupied.path)
    for (path, file) in site.files {
        #expect(try Data(contentsOf: folder.appendingPathComponent(path)) == file.read())
    }
    #expect(Set(try manager.contentsOfDirectory(atPath: parent.path)) == ["review-blog", "review-blog-2", "review-blog-3"])
}

@Test func failedExportLeavesNoPartialFolderOrEscapingFiles() throws {
    let manager = FileManager.default
    let parent = manager.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    try manager.createDirectory(at: parent, withIntermediateDirectories: false)
    defer { try? manager.removeItem(at: parent) }
    let valid = try renderSample()
    for invalid in ["../escape.html", "/index.html", "posts//index.html", "posts/.private", "posts/%2e%2e"] {
        var files = valid.files
        files[invalid] = valid.files[BlogSite.homePath]
        let site = BlogSite(files: files, folderName: valid.folderName)
        #expect(throws: BlogError.invalidPath) { try BlogExporter.write(site, inside: parent) }
        #expect(try manager.contentsOfDirectory(atPath: parent.path).isEmpty)
    }
}

private func html(_ site: BlogSite, at path: String) throws -> String {
    let file = try #require(site.files[path])
    #expect(file.format == .html)
    return String(decoding: try file.read(), as: UTF8.self)
}

private func renderSample(images: [DreamImage] = []) throws -> BlogSite {
    let dream = DreamDraft(title: "Synthetic", body: "A moonlit bridge", images: images)
    let post = BlogPost(saved: DreamEntry(id: UUID(), dream: dream, revision: 1))
    return try render(title: "Review", posts: [post], language: .english, limits: .defaults)
}

private func render(title: String, posts: [BlogPost], language: InterfaceLanguage, limits: BlogLimits) throws -> BlogSite {
    var renderer = try BlogRenderer(title: title, language: language, limits: limits)
    for post in posts.sorted(by: { $0.date > $1.date }) { try renderer.append(post) }
    return try renderer.finish()
}

private func picture(_ type: UTType, orientation: Int = 1, opacity: CGFloat = 1) throws -> Data {
    let context = try #require(CGContext(data: nil, width: 2000, height: 400, bitsPerComponent: 8, bytesPerRow: 0,
                                        space: CGColorSpaceCreateDeviceRGB(),
                                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
    context.setFillColor(red: 0.1, green: 0.2, blue: 0.5, alpha: opacity)
    context.fill(CGRect(x: 0, y: 0, width: 2000, height: 400))
    let image = try #require(context.makeImage())
    let data = NSMutableData()
    let destination = try #require(CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil))
    let properties: [CFString: Any] = [
        kCGImagePropertyOrientation: orientation,
        kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 32, kCGImagePropertyGPSLongitude: 42],
        kCGImagePropertyPNGDictionary: [kCGImagePropertyPNGComment: "synthetic-private-image-comment"]
    ]
    CGImageDestinationAddImage(destination, image, properties as CFDictionary)
    try #require(CGImageDestinationFinalize(destination))
    return data as Data
}
