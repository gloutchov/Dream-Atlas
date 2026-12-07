import DreamAtlasCore
import Foundation

struct OllamaResponse: Sendable {
    let code: Int
    let data: Data
}

struct OllamaTransport: Sendable {
    typealias Sender = @Sendable (URLRequest) async throws -> OllamaResponse
    let send: Sender

    init(limits: OllamaLimits) {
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
            let connection = request.url?.path == "/api/chat" ? generation : probes
            let (bytes, response) = try await connection.session.bytes(for: request)
            guard let http = response as? HTTPURLResponse else { throw OllamaError.invalidResponse }
            guard (200...299).contains(http.statusCode) || (500...599).contains(http.statusCode) else {
                return OllamaResponse(code: http.statusCode, data: Data())
            }
            guard http.expectedContentLength <= limits.responseBytes else { throw OllamaError.invalidResponse }
            var data = Data()
            for try await byte in bytes {
                guard data.count < limits.responseBytes else { throw OllamaError.invalidResponse }
                data.append(byte)
            }
            return OllamaResponse(code: http.statusCode, data: data)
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
