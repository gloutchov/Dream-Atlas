import DreamAtlasCore
import Foundation

struct BlogHTML {
    let title: String
    let language: InterfaceLanguage
    let stylePath: String
    let logoPath: String?

    private var italian: Bool { language == .italian }

    func homeStart() -> String {
        let logo = logoPath.map { "<img class=\"masthead-logo\" src=\"\($0)\" alt=\"\">" } ?? ""
        return pageStart(title: title, root: "") + """
        <main class="shell">
          <header class="masthead">
            \(logo)
            <h1>\(escape(title))</h1>
          </header>
        """
    }

    var homeListStart: String {
        "<ul class=\"post-list\" aria-label=\"\(italian ? "Racconti" : "Stories")\">"
    }

    func homeEnd(postCount: Int) -> String {
        let noun = italian
            ? (postCount == 1 ? "racconto" : "racconti")
            : (postCount == 1 ? "story" : "stories")
        let count = postCount.formatted(.number.locale(Locale(identifier: italian ? "it_IT" : "en_US")))
        return (postCount > 1 ? "</ul>" : "") + "<p class=\"post-count\">\(count) \(noun)</p></main>\n" + pageEnd
    }

    func card(_ post: BlogPost, story: StoryDocument, path: String, cover: BlogPicture?, featured: Bool) -> String {
        let words = story.plainText.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let short = String(words.prefix(160)) + (words.count > 160 ? "…" : "")
        let description = short.isEmpty ? "" : "<p>\(escape(short))</p>"
        let loading = featured ? "eager" : "lazy"
        let sizes = featured ? "(max-width: 43rem) 100vw, 35rem" : "(max-width: 36rem) 100vw, 22rem"
        let image = cover.map {
            "<img class=\"cover\" \($0.attributes(root: "", sizes: sizes)) alt=\"\" loading=\"\(loading)\">"
        } ?? ""
        let tag = featured ? "article" : "li"
        let style = featured ? "card featured" : "card"
        return """
        <\(tag) class="\(style)">
          <div class="card-media" aria-hidden="true">\(image)</div>
          <div class="card-text">
            \(date(post.date))
            <h2><a href="\(path)">\(escape(post.title))</a></h2>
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
          <nav aria-label="\(italian ? "Navigazione" : "Navigation")">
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
