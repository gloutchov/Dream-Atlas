import DreamAtlasCore
import Foundation

struct BlogHTML {
    let title: String
    let language: InterfaceLanguage

    private var italian: Bool { language == .italian }

    func home(cards: [String]) -> String {
        page(title: title, root: "", body: """
        <main class="shell">
          <header class="masthead">
            <h1>\(escape(title))</h1>
          </header>
          <ul class="post-list" aria-label="\(italian ? "Racconti" : "Stories")">
            \(cards.joined(separator: "\n"))
          </ul>
        </main>
        """)
    }

    func card(_ post: BlogPost, path: String, cover: BlogPicture?) -> String {
        let words = post.story.plainText.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let short = String(words.prefix(160)) + (words.count > 160 ? "…" : "")
        let description = short.isEmpty ? "" : "<p>\(escape(short))</p>"
        let image = cover.map { "<img class=\"cover\" src=\"\($0.path)\" alt=\"\" loading=\"lazy\">" } ?? ""
        return """
        <li class="card">
          \(image)
          <div class="card-text">
            \(date(post.date))
            <h2><a href="\(path)">\(escape(post.title))</a></h2>
            \(description)
          </div>
        </li>
        """
    }

    func article(_ post: BlogPost, pictures: [UUID: BlogPicture]) -> String {
        var story = BlogStoryHTML(italian: italian)
        let content = story.render(post.story, pictures: pictures)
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
        """
        <!doctype html>
        <html lang="\(italian ? "it" : "en")">
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1">
          <meta name="referrer" content="no-referrer">
          <meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'none'; img-src 'self' file: \(BlogSite.previewScheme):; style-src 'self' file: \(BlogSite.previewScheme): 'unsafe-inline'; base-uri 'none'; form-action 'none'">
          <title>\(escape(title))</title>
          <link rel="stylesheet" href="\(root)styles/site.css">
        </head>
        <body>
        \(body)
        </body>
        </html>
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
