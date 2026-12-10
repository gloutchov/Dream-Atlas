import DreamAtlasBlog
import DreamAtlasCore
import SwiftUI
import WebKit

struct BlogPreview: View {
    let site: BlogSite
    let homeRequest: Int
    let language: InterfaceLanguage
    @State private var status = BlogPreviewStatus.loading

    var body: some View {
        BlogWebView(site: site, homeRequest: homeRequest) { status = $0 }
            .opacity(status == .ready ? 1 : 0)
            .accessibilityHidden(status != .ready)
            .overlay {
                switch status {
                case .loading:
                    ProgressView(BlogString.loadingPreview.text(in: language))
                case .failed:
                    ContentUnavailableView {
                        Label(BlogString.previewFailed.text(in: language), systemImage: "exclamationmark.circle")
                    } description: {
                        Text(BlogString.previewRetry.text(in: language))
                    }
                case .ready: EmptyView()
                }
            }
    }
}

private enum BlogPreviewStatus { case loading, ready, failed }

private struct BlogWebView: NSViewRepresentable {
    let site: BlogSite
    let homeRequest: Int
    let onStatus: (BlogPreviewStatus) -> Void

    func makeCoordinator() -> BlogPreviewSource {
        BlogPreviewSource(site: site, homeRequest: homeRequest, onStatus: onStatus)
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
private final class BlogPreviewSource: NSObject, WKURLSchemeHandler, WKNavigationDelegate {
    private let site: BlogSite
    private let onStatus: (BlogPreviewStatus) -> Void
    var homeRequest: Int

    init(site: BlogSite, homeRequest: Int, onStatus: @escaping (BlogPreviewStatus) -> Void) {
        self.site = site
        self.homeRequest = homeRequest
        self.onStatus = onStatus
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

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        onStatus(.loading)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        onStatus(.ready)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) {
        report(error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
        report(error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        onStatus(.failed)
    }

    private func report(_ error: any Error) {
        let error = error as NSError
        if error.domain != NSURLErrorDomain || error.code != NSURLErrorCancelled {
            onStatus(.failed)
        }
    }

    func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
        guard let url = task.request.url, let file = site.previewFile(at: url), let data = try? file.read() else {
            task.didFailWithError(URLError(.resourceUnavailable))
            return
        }
        let encoding = file.format == .html || file.format == .css ? "utf-8" : nil
        task.didReceive(URLResponse(url: url, mimeType: file.format.mimeType,
                                    expectedContentLength: file.byteCount, textEncodingName: encoding))
        task.didReceive(data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: any WKURLSchemeTask) {}
}
