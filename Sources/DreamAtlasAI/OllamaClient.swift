import DreamAtlasCore
import Foundation

package struct OllamaClient: LocalAIModelClient {
    private let http: LocalAIHTTP
    package var limits: LocalAILimits { http.limits }

    package init(port: Int, limits: LocalAILimits) {
        self.init(port: port, limits: limits, send: LocalAITransport(limits: limits).send)
    }

    init(port: Int, limits: LocalAILimits, send: @escaping LocalAITransport.Sender) {
        http = LocalAIHTTP(port: port, limits: limits, send: send)
    }

    package func localModels() async throws -> [String] {
        try await requireCloudDisabled()
        let response: ModelList = try await request(.ollamaTags)
        return Set(response.models.filter(\.isLocal).map(\.name).filter(LocalAIProvider.ollama.acceptsModelID)).sorted()
    }

    package func complete(model: String, instructions: String, input: String, output: DreamAIOutput) async throws -> String {
        guard LocalAIProvider.ollama.acceptsModelID(model) else { throw LocalAIError.modelUnavailable }
        guard try await localModels().contains(model) else { throw LocalAIError.modelUnavailable }
        let info: ModelInfo = try await request(.ollamaShow, body: JSONEncoder().encode(ModelQuery(model: model)))
        guard info.isLocal, info.capabilities.contains("completion") else { throw LocalAIError.modelUnavailable }

        let requestBody = ChatRequest(model: model, messages: [
            .init(role: "system", content: instructions),
            .init(role: "user", content: input)
        ], format: ChatRequest.Format(output),
        options: .init(num_predict: limits.outputTokens, temperature: limits.generation.temperature,
                       num_ctx: limits.generation.contextTokens))
        let body = try JSONEncoder().encode(requestBody)
        try await requireCloudDisabled()
        let result: ChatResponse = try await request(.ollamaChat, body: body)
        guard result.isLocal, result.model == model, result.done, result.done_reason == "stop",
              result.message.role == "assistant", result.message.tool_calls?.isEmpty != false,
              !result.message.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw LocalAIError.invalidResponse
        }
        return result.message.content
    }

    private func requireCloudDisabled() async throws {
        let status: Status
        do {
            status = try await request(.ollamaStatus)
        } catch LocalAIError.invalidResponse {
            throw LocalAIError.cloudStatusUnavailable
        }
        guard status.cloud.disabled else { throw LocalAIError.cloudActive }
    }

    private func request<T: Decodable>(_ route: LocalAIRoute, body: Data? = nil) async throws -> T {
        let response = try await http.request(route, body: body)
        if route == .ollamaChat, AIContextFailure.canReportContext(response.code), AIContextFailure.matches(response.data) {
            throw LocalAIError.contextExceeded
        }
        if response.code == 404 && (route == .ollamaShow || route == .ollamaChat) { throw LocalAIError.modelUnavailable }
        if (500...599).contains(response.code) {
            if route == .ollamaChat,
               let failure = try? JSONDecoder().decode(ServerFailure.self, from: response.data),
               failure.isModelMemoryError {
                throw LocalAIError.insufficientMemory
            }
            throw LocalAIError.serverFailure
        }
        guard response.code == 200,
              let value = try? JSONDecoder().decode(T.self, from: response.data) else {
            throw LocalAIError.invalidResponse
        }
        return value
    }

    private struct ServerFailure: Decodable {
        let error: String

        var isModelMemoryError: Bool {
            let text = error.lowercased()
            return text.hasPrefix("model requires more system memory") ||
                (text.hasPrefix("model requires ") && text.contains(" but only ") && text.contains(" are available"))
        }
    }

    private struct Status: Decodable {
        struct Cloud: Decodable { let disabled: Bool }
        let cloud: Cloud
    }

    fileprivate protocol ModelLocation {
        var remote_host: String? { get }
        var remote_model: String? { get }
    }

    private struct ModelList: Decodable {
        struct Model: Decodable, ModelLocation {
            let name: String
            let remote_host: String?
            let remote_model: String?
        }
        let models: [Model]
    }

    private struct ModelQuery: Encodable { let model: String }

    private struct ModelInfo: Decodable, ModelLocation {
        let capabilities: [String]
        let remote_host: String?
        let remote_model: String?
    }

    private struct ChatRequest: Encodable {
        struct Message: Encodable { let role: String; let content: String }
        struct Options: Encodable {
            let num_predict: Int
            let temperature: Double
            let num_ctx: Int?
        }
        enum Format: Encodable {
            case json
            case schema(AIResponseSchema)

            init?(_ output: DreamAIOutput) {
                switch output {
                case .text: return nil
                case .corrections: self = .json
                case .wiki: self = .schema(.wiki)
                }
            }

            func encode(to encoder: any Encoder) throws {
                var value = encoder.singleValueContainer()
                switch self {
                case .json: try value.encode("json")
                case let .schema(schema): try value.encode(schema)
                }
            }
        }

        let model: String
        let messages: [Message]
        let format: Format?
        let options: Options
        let stream = false
    }

    private struct ChatResponse: Decodable, ModelLocation {
        struct Message: Decodable {
            struct ToolCall: Decodable {}
            let role: String
            let content: String
            let tool_calls: [ToolCall]?
        }
        let model: String
        let done: Bool
        let done_reason: String?
        let message: Message
        let remote_host: String?
        let remote_model: String?
    }
}

private extension OllamaClient.ModelLocation {
    var isLocal: Bool { (remote_host ?? "").isEmpty && (remote_model ?? "").isEmpty }
}
