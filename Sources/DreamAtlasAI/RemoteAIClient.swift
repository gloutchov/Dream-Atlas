import DreamAtlasCore
import Foundation

package enum RemoteAIError: Error, Equatable {
    case credential, keychain, model, workspace, unavailable, timedOut, rateLimited, rejected, invalidResponse, contextExceeded
}

package struct RemoteAIClient: DreamAIClient {
    typealias Sender = @Sendable (URLRequest) async throws -> (Int, Data)

    package let limits: LocalAILimits
    private let provider: RemoteAIProvider
    private let key: String
    private let workspace: String?
    private let send: Sender

    package init(provider: RemoteAIProvider, key: String, workspace: String? = nil, limits: LocalAILimits) {
        let transport = RemoteAITransport(responseBytes: limits.responseBytes)
        self.init(provider: provider, key: key, workspace: workspace, limits: limits, send: transport.send)
    }

    init(provider: RemoteAIProvider, key: String, workspace: String? = nil, limits: LocalAILimits, send: @escaping Sender) {
        self.provider = provider
        self.key = key
        self.workspace = workspace
        self.limits = limits
        self.send = send
    }

    package func availableModels() async throws -> [String] {
        var cursor: String?
        var visited = Set<String>()
        var models = Set<String>()
        for _ in 0..<20 {
            guard let url = provider.catalogURL(cursor: cursor) else { throw RemoteAIError.invalidResponse }
            let data = try await request(url, body: nil)
            let page = try provider.catalogPage(from: data)
            models.formUnion(page.models.filter(provider.acceptsModelID))
            guard let next = page.cursor, !next.isEmpty else { return models.sorted() }
            guard next.utf8.count <= 2048, visited.insert(next).inserted else { throw RemoteAIError.invalidResponse }
            cursor = next
        }
        throw RemoteAIError.invalidResponse
    }

    package func complete(model: String, instructions: String, input: String, output: DreamAIOutput) async throws -> String {
        guard provider.acceptsModelID(model), let url = provider.generationURL(model: model) else { throw RemoteAIError.model }
        let body = try provider.generationBody(model: model, instructions: instructions, input: input,
                                               maxTokens: limits.outputTokens, structured: output != .text)
        let data = try await request(url, body: body)
        return try provider.generatedText(from: data)
    }

    private func request(_ url: URL, body: Data?) async throws -> Data {
        try Task.checkCancellation()
        guard url.scheme == "https", url.host == provider.host else { throw RemoteAIError.unavailable }
        guard LocalAIClient.validCredential(key) else { throw RemoteAIError.credential }
        if let workspace {
            guard provider == .claude, RemoteAIProvider.acceptsIdentifier(workspace) else { throw RemoteAIError.workspace }
        }
        let timeout = body == nil ? limits.probeSeconds : limits.generationSeconds
        var request = URLRequest(url: url, timeoutInterval: Double(timeout))
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        switch provider {
        case .gemini: request.setValue(key, forHTTPHeaderField: "x-goog-api-key")
        case .claude:
            request.setValue(key, forHTTPHeaderField: "x-api-key")
            request.setValue("2026-10-21", forHTTPHeaderField: "anthropic-version")
            request.setValue(workspace, forHTTPHeaderField: "anthropic-workspace-id")
        case .openAI, .grok:
            request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = body
        }

        let (status, data): (Int, Data)
        do { (status, data) = try await send(request) }
        catch is CancellationError { throw CancellationError() }
        catch let error as RemoteAIError { throw error }
        catch {
            try Task.checkCancellation()
            if (error as? URLError)?.code == .timedOut { throw RemoteAIError.timedOut }
            throw RemoteAIError.unavailable
        }
        try Task.checkCancellation()
        if body != nil, AIContextFailure.canReportContext(status), data.count <= limits.responseBytes,
           AIContextFailure.matches(data) {
            throw RemoteAIError.contextExceeded
        }
        switch status {
        case 200...299:
            guard data.count <= limits.responseBytes else { throw RemoteAIError.invalidResponse }
            return data
        case 401, 403: throw RemoteAIError.credential
        case 404: throw RemoteAIError.model
        case 429: throw RemoteAIError.rateLimited
        case 400...499: throw RemoteAIError.rejected
        default: throw RemoteAIError.unavailable
        }
    }
}

func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
    guard let result = try? JSONDecoder().decode(type, from: data) else { throw RemoteAIError.invalidResponse }
    return result
}
