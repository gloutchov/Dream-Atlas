import DreamAtlasCore
import Foundation

package enum PagesError: Error, Equatable {
    case credential, keychain, destination, setup, customDomain, protectedFolder, conflict, rateLimit, network, invalidResponse
    case editionTooLarge(PagesSizeLimit), editionUnavailable
}

struct PagesHTTPResponse: Sendable {
    let data: Data
    let status: Int
    let limited: Bool

    init(data: Data, status: Int, limited: Bool = false) {
        self.data = data
        self.status = status
        self.limited = limited
    }
}

struct PagesAPI: Sendable {
    typealias Sender = @Sendable (URLRequest) async throws -> PagesHTTPResponse

    let destination: PagesDestination
    private let timeout: Int
    private let token: String
    private let send: Sender

    init(destination: PagesDestination, token: String, timeout: Int, send: @escaping Sender) {
        self.destination = destination
        self.timeout = timeout
        self.token = token
        self.send = send
    }

    static func network(timeout: Int) -> Sender {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCredentialStorage = nil
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.urlCache = nil
        configuration.timeoutIntervalForResource = Double(timeout)
        let transport = Transport(configuration: configuration)
        return { request in try await transport.send(request) }
    }

    private final class Transport: Sendable {
        let session: URLSession

        init(configuration: URLSessionConfiguration) {
            session = URLSession(configuration: configuration, delegate: NoRedirect(), delegateQueue: nil)
        }

        deinit { session.invalidateAndCancel() }

        func send(_ request: URLRequest) async throws -> PagesHTTPResponse {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw PagesError.invalidResponse }
            let limited = http.value(forHTTPHeaderField: "Retry-After") != nil
                || http.value(forHTTPHeaderField: "X-RateLimit-Remaining") == "0"
            return PagesHTTPResponse(data: data, status: http.statusCode, limited: limited)
        }
    }

    func get<T: Decodable>(_ path: String, recursive: Bool = false, missing: PagesError = .destination) async throws -> T {
        try await request(path, method: "GET", data: nil, recursive: recursive, missing: missing)
    }

    func write<T: Decodable>(_ path: String, method: String = "POST", body: some Encodable) async throws -> T {
        let data = try JSONEncoder().encode(body)
        return try await request(path, method: method, data: data, recursive: false, missing: .destination)
    }

    private func request<T: Decodable>(_ path: String, method: String, data: Data?,
                                       recursive: Bool, missing: PagesError) async throws -> T {
        try Task.checkCancellation()
        var endpoint = URLComponents()
        endpoint.scheme = "https"
        endpoint.host = "api.github.com"
        endpoint.path = "/repos/\(destination.name)\(path)"
        if recursive { endpoint.queryItems = [URLQueryItem(name: "recursive", value: "1")] }
        guard let url = endpoint.url else { throw PagesError.destination }
        var request = URLRequest(url: url, timeoutInterval: Double(timeout))
        request.httpMethod = method
        request.httpBody = data
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        if data != nil { request.setValue("application/json", forHTTPHeaderField: "Content-Type") }

        let response: PagesHTTPResponse
        do {
            response = try await send(request)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as PagesError {
            throw error
        } catch {
            try Task.checkCancellation()
            throw PagesError.network
        }

        switch response.status {
        case 200...299:
            guard response.data.count <= 8 * 1024 * 1024,
                  let decoded = try? JSONDecoder().decode(T.self, from: response.data) else {
                throw PagesError.invalidResponse
            }
            return decoded
        case 429: throw PagesError.rateLimit
        case 403 where response.limited: throw PagesError.rateLimit
        case 401, 403: throw PagesError.credential
        case 404: throw missing
        case 409 where method == "PATCH", 422 where method == "PATCH": throw PagesError.conflict
        case 500...599: throw PagesError.network
        default: throw PagesError.invalidResponse
        }
    }

    private final class NoRedirect: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }
}
