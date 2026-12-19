import DreamAtlasCore
import Foundation

package enum RemoteAIError: Error, Equatable {
    case credential, keychain, model, workspace, unavailable, timedOut, rateLimited, rejected, invalidResponse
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

    package func verify(model: String) async throws {
        let data = try await request(model: model, body: nil)
        let metadata = try decode(RemoteAIModelMetadata.self, from: data)
        if provider == .gemini {
            guard metadata.name == "models/\(model)", metadata.supportedGenerationMethods?.contains("generateContent") == true
            else { throw RemoteAIError.model }
        } else {
            guard let id = metadata.id, provider.acceptsModelID(id) else { throw RemoteAIError.invalidResponse }
            if provider == .grok {
                guard metadata.input_modalities?.contains("text") == true, metadata.output_modalities?.contains("text") == true
                else { throw RemoteAIError.model }
            }
        }
    }

    package func complete(model: String, instructions: String, input: String, structured: Bool) async throws -> String {
        let body = try provider.generationBody(model: model, instructions: instructions, input: input,
                                               maxTokens: limits.outputTokens, structured: structured)
        let data = try await request(model: model, body: body)
        return try provider.generatedText(from: data)
    }

    private func request(model: String, body: Data?) async throws -> Data {
        try Task.checkCancellation()
        guard provider.acceptsModelID(model) else { throw RemoteAIError.model }
        guard LocalAIClient.validCredential(key) else { throw RemoteAIError.credential }
        if let workspace {
            guard provider == .claude, RemoteAIProvider.acceptsIdentifier(workspace) else { throw RemoteAIError.workspace }
        }
        guard let url = provider.endpoint(model: model, generating: body != nil) else { throw RemoteAIError.model }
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

private struct RemoteAIModelMetadata: Decodable {
    let id: String?
    let name: String?
    let supportedGenerationMethods: [String]?
    let input_modalities: [String]?
    let output_modalities: [String]?
}

func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
    guard let result = try? JSONDecoder().decode(type, from: data) else { throw RemoteAIError.invalidResponse }
    return result
}
