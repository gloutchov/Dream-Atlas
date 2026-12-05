import DreamAtlasBlog
import SwiftUI
import WebKit

struct BlogPreview: NSViewRepresentable {
    let site: BlogSite
    let homeRequest: Int

    func makeCoordinator() -> BlogPreviewSource {
        BlogPreviewSource(site: site, homeRequest: homeRequest)
    }

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = false
        configuration.setURLSchemeHandler(context.coordinator, forURLScheme: BlogSite.previewScheme)
        let web = WKWebView(frame: .zero, configuration: configuration)
        web.navigationDelegate = context.coordinator
        context.coordinator.loadHome(in: web)
        return web
    }

    func updateNSView(_ web: WKWebView, context: Context) {
        if context.coordinator.homeRequest != homeRequest {
            context.coordinator.homeRequest = homeRequest
            context.coordinator.loadHome(in: web)
        }
    }
}

@MainActor
final class BlogPreviewSource: NSObject, WKURLSchemeHandler, WKNavigationDelegate {
    private let site: BlogSite
    var homeRequest: Int

    init(site: BlogSite, homeRequest: Int) {
        self.site = site
        self.homeRequest = homeRequest
    }

    func loadHome(in web: WKWebView) {
        let address = "\(BlogSite.previewScheme)://\(BlogSite.previewHost)/\(BlogSite.homePath)"
        guard let url = URL(string: address) else { return }
        web.load(URLRequest(url: url))
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard action.targetFrame?.isMainFrame == true, let url = action.request.url,
              site.previewFile(at: url)?.format == .html else { return .cancel }
        return .allow
    }

    func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
        guard let url = task.request.url, let file = site.previewFile(at: url) else {
            task.didFailWithError(URLError(.resourceUnavailable))
            return
        }
        let encoding = file.format == .html || file.format == .css ? "utf-8" : nil
        task.didReceive(URLResponse(url: url, mimeType: file.format.mimeType,
                                    expectedContentLength: file.data.count, textEncodingName: encoding))
        task.didReceive(file.data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: any WKURLSchemeTask) {}
}
