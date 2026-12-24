import Foundation

struct RemoteAITransport: Sendable {
    private let responseBytes: Int

    init(responseBytes: Int) {
        self.responseBytes = responseBytes
    }

    func send(_ request: URLRequest) async throws -> (Int, Data) {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCredentialStorage = nil
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.timeoutIntervalForResource = request.timeoutInterval
        let session = URLSession(configuration: configuration, delegate: RejectRedirects(), delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        let (bytes, response) = try await session.bytes(for: request)
        guard let http = response as? HTTPURLResponse else { throw RemoteAIError.invalidResponse }
        let contextError = request.httpMethod == "POST" && AIContextFailure.canReportContext(http.statusCode)
        guard (200...299).contains(http.statusCode) || contextError else { return (http.statusCode, Data()) }
        guard http.expectedContentLength <= responseBytes else { throw RemoteAIError.invalidResponse }
        var data = Data()
        for try await byte in bytes {
            try Task.checkCancellation()
            guard data.count < responseBytes else { throw RemoteAIError.invalidResponse }
            data.append(byte)
        }
        return (http.statusCode, data)
    }

    private final class RejectRedirects: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }
}
