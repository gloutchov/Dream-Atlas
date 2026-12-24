import DreamAtlasCore
import Foundation

struct LocalAIResponse: Sendable {
    let code: Int
    let data: Data
}

struct LocalAITransport: Sendable {
    typealias Sender = @Sendable (URLRequest) async throws -> LocalAIResponse
    let send: Sender

    init(limits: LocalAILimits) {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCredentialStorage = nil
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.connectionProxyDictionary = [
            "HTTPEnable": false, "HTTPSEnable": false, "SOCKSEnable": false,
            "ProxyAutoConfigEnable": false, "ProxyAutoDiscoveryEnable": false
        ]
        configuration.timeoutIntervalForResource = Double(limits.probeSeconds)
        let probes = Connection(configuration)
        configuration.timeoutIntervalForResource = Double(limits.generationSeconds)
        let generation = Connection(configuration)
        send = { request in
            let route = request.url.flatMap { LocalAIRoute(rawValue: $0.path) }
            let connection = route?.generatesText == true ? generation : probes
            let (bytes, response) = try await connection.session.bytes(for: request)
            guard let http = response as? HTTPURLResponse else { throw LocalAIError.invalidResponse }
            // The scope probe needs only the denial. A successful response may list credentials.
            let contextError = route?.generatesText == true && AIContextFailure.canReportContext(http.statusCode)
            let keepBody = route == .unslothKeyScope ? http.statusCode == 403
                : (200...299).contains(http.statusCode) || (500...599).contains(http.statusCode) || contextError
            guard keepBody else {
                return LocalAIResponse(code: http.statusCode, data: Data())
            }
            guard http.expectedContentLength <= limits.responseBytes else { throw LocalAIError.invalidResponse }
            var data = Data()
            for try await byte in bytes {
                guard data.count < limits.responseBytes else { throw LocalAIError.invalidResponse }
                data.append(byte)
            }
            return LocalAIResponse(code: http.statusCode, data: data)
        }
    }

    private final class Connection: Sendable {
        let session: URLSession

        init(_ configuration: URLSessionConfiguration) {
            session = URLSession(configuration: configuration, delegate: RejectRedirects(), delegateQueue: nil)
        }

        deinit { session.invalidateAndCancel() }
    }

    private final class RejectRedirects: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
                        completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }
}
