import DreamAtlasCore
import Foundation

struct BlogHTML {
    let title: String
    let language: InterfaceLanguage
    let stylePath: String
    let logoPath: String?
    let siteURL: URL?

    private var italian: Bool { language == .italian }

    func homeStart() -> String {
        pageStart(title: title, root: "") + "<main class=\"shell\">\n" + masthead(root: "", home: true)
    }

    private func masthead(root: String, home: Bool = false) -> String {
        let logo = logoPath.map { "<img class=\"masthead-logo\" src=\"\(root)\($0)\" alt=\"\">" } ?? ""
        let heading = home ? "<h1>\(escape(title))</h1>" : "<p class=\"masthead-title\">\(escape(title))</p>"
        let style = home ? "masthead" : "masthead masthead-compact"
        return """
        <header class="\(style)">
          \(logo)
          \(heading)
          \(siteLink)
        </header>
        """
    }

    var homeListStart: String {
        """
        <section class="story-index" aria-labelledby="story-index-title">
          <h2 id="story-index-title">\(italian ? "Altri racconti" : "More stories")</h2>
          <ul class="post-list" role="list">
        """
    }

    func homeEnd(postCount: Int, hasArchive: Bool) -> String {
        let noun = italian
            ? (postCount == 1 ? "racconto" : "racconti")
            : (postCount == 1 ? "story" : "stories")
        let count = postCount.formatted(.number.locale(Locale(identifier: italian ? "it_IT" : "en_US")))
        let archiveLink = hasArchive ? "<a href=\"\(BlogSite.archivePath)\">\(archiveTitle)</a>" : ""
        return (postCount > 1 ? "</ul>\n</section>\n" : "") + """
        <footer class="edition-footer">
          <p class="post-count">\(count) \(noun)</p>
          \(archiveLink)
        </footer>
        </main>
        """ + pageEnd
    }

    private var archiveTitle: String { italian ? "Cosa ti sei perso…" : "What you missed…" }

    func archive(_ entries: [BlogArchiveEntry]) -> String {
        let sections = Dictionary(grouping: entries, by: \.year).sorted { $0.key > $1.key }.map { year, posts in
            let rows = posts.map { "<li>\(escape($0.title))</li>" }.joined(separator: "\n")
            return "<section><h2>\(year)</h2><ul>\(rows)</ul></section>"
        }.joined(separator: "\n")
        return page(title: "\(archiveTitle) · \(title)", root: "", body: """
        <main class="shell article-shell">
          \(masthead(root: ""))
          <nav class="page-nav" aria-label="\(italian ? "Navigazione" : "Navigation")">
            <a class="back" href="index.html">\(italian ? "Pagina iniziale" : "Home page")</a>
          </nav>
          <div class="archive">
            <header class="article-header">
              <h1>\(archiveTitle)</h1>
              <p>\(italian ? "Racconti pubblicati in passato e assenti da questa edizione." : "Previously published stories absent from this edition.")</p>
            </header>
            \(sections)
          </div>
        </main>
        """)
    }

    func card(_ post: BlogPost, story: StoryDocument, path: String, cover: BlogPicture?, featured: Bool) -> String {
        let words = story.plainText.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let short = String(words.prefix(160)) + (words.count > 160 ? "…" : "")
        let description = short.isEmpty ? "" : "<p>\(escape(short))</p>"
        let loading = featured ? "eager" : "lazy"
        let sizes = featured
            ? "(max-width: 46rem) calc(100vw - 2rem), min(62vw, 47rem)"
            : "(min-width: 55rem) min(32vw, 25rem), (min-width: 37rem) 47vw, calc(100vw - 2rem)"
        let image = cover.map {
            "<img class=\"cover\" \($0.attributes(root: "", sizes: sizes)) alt=\"\" loading=\"\(loading)\">"
        } ?? ""
        let tag = featured ? "article" : "li"
        let style = featured ? "card featured" : "card"
        let heading = featured ? "h2" : "h3"
        return """
        <\(tag) class="\(style)">
          <div class="card-media" aria-hidden="true">\(image)</div>
          <div class="card-text">
            \(date(post.date))
            <\(heading)><a class="story-link" href="\(path)">\(escape(post.title))</a></\(heading)>
            \(description)
          </div>
        </\(tag)>
        """
    }

    func article(_ post: BlogPost, story: StoryDocument, pictures: [UUID: BlogPicture]) -> String {
        var renderer = BlogStoryHTML(italian: italian)
        let content = renderer.render(story, pictures: pictures)
        return page(title: "\(post.title) · \(title)", root: "../", body: """
        <main class="shell article-shell">
          \(masthead(root: "../"))
          <nav class="page-nav" aria-label="\(italian ? "Navigazione" : "Navigation")">
            <a class="back" href="../index.html">\(italian ? "Tutti i racconti" : "All stories")</a>
          </nav>
          <article>
            <header class="article-header">
              \(date(post.date))
              <h1>\(escape(post.title))</h1>
            </header>
            <div class="story">\(content)</div>
          </article>
        </main>
        """)
    }

    private var siteLink: String {
        guard let siteURL else { return "" }
        let label = italian ? "Vai al sito principale" : "Go to the main website"
        return """
        <a class="site-link" href="\(escape(siteURL.absoluteString))" rel="noreferrer" aria-label="\(label)" title="\(label)">
          <svg viewBox="0 0 24 24" aria-hidden="true" focusable="false">
            <path d="M3 11 12 3.5 21 11 M5.5 9.5V20h13V9.5 M9.5 20v-6h5v6"/>
          </svg>
        </a>
        """
    }

    private func date(_ date: Date) -> String {
        let style = Date.FormatStyle(date: .long, time: .omitted,
                                     locale: Locale(identifier: italian ? "it_IT" : "en_US"),
                                     calendar: DreamDay.calendar, timeZone: .gmt)
        return "<time datetime=\"\(DreamDay.isoDate(date))\">\(escape(date.formatted(style)))</time>"
    }

    private func page(title: String, root: String, body: String) -> String {
        pageStart(title: title, root: root) + body + pageEnd
    }

    private var pageEnd: String { "\n</body>\n</html>" }

    private func pageStart(title: String, root: String) -> String {
        let icon = logoPath.map { "\n  <link rel=\"icon\" type=\"image/png\" href=\"\(root)\($0)\">" } ?? ""
        return """
        <!doctype html>
        <html lang="\(italian ? "it" : "en")">
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1">
          <meta name="referrer" content="no-referrer">
          <meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'none'; img-src 'self' file: \(BlogSite.previewScheme):; style-src 'self' file: \(BlogSite.previewScheme): 'unsafe-inline'; base-uri 'none'; form-action 'none'">
          <title>\(escape(title))</title>
          <link rel="stylesheet" href="\(root)\(stylePath)">\(icon)
        </head>
        <body>

        """
    }
}

func escape(_ value: String) -> String {
    value.replacingOccurrences(of: "&", with: "&amp;")
        .replacingOccurrences(of: "<", with: "&lt;")
        .replacingOccurrences(of: ">", with: "&gt;")
        .replacingOccurrences(of: "\"", with: "&quot;")
        .replacingOccurrences(of: "'", with: "&#39;")
}
