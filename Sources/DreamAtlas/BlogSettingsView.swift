import DreamAtlasBlog
import DreamAtlasCore
import SwiftUI

enum BlogPreference {
    static let titleKey = "blog.title"
    static let siteURLKey = "blog.siteURL"

    static func resolvedTitle(_ value: String, language: InterfaceLanguage) -> String {
        let title = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return title.isEmpty ? BlogString.defaultSiteTitle.text(in: language) : title
    }
}

struct BlogTitleField: View {
    @Binding var title: String
    let language: InterfaceLanguage

    var body: some View {
        let editable = Binding(get: { title }, set: { title = String($0.prefix(BlogRenderer.titleLimit)) })
        TextField(BlogString.siteTitle.text(in: language), text: editable,
                  prompt: Text(BlogString.defaultSiteTitle.text(in: language)))
    }
}

struct BlogSettingsView: View {
    let language: InterfaceLanguage
    @AppStorage(BlogPreference.titleKey) private var title = ""
    @AppStorage(BlogPreference.siteURLKey) private var siteURL = ""

    var body: some View {
        Form {
            BlogTitleField(title: $title, language: language)
            TextField(BlogString.siteURL.text(in: language), text: $siteURL,
                      prompt: Text("https://example.com"))
        }
        .formStyle(.grouped)
    }
}
