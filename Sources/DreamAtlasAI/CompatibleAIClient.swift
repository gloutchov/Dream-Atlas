import DreamAtlasCore
import Foundation

struct CompatibleAIClient: LocalAIModelClient {
    let provider: LocalAIProvider
    let credential: String?
    private let http: LocalAIHTTP
    var limits: LocalAILimits { http.limits }

    init(provider: LocalAIProvider, port: Int, limits: LocalAILimits, credential: String?,
         send: @escaping LocalAITransport.Sender) {
        self.provider = provider
        self.credential = credential
        http = LocalAIHTTP(port: port, limits: limits, send: send)
    }

    func localModels() async throws -> [String] {
        let ids: [String]
        switch provider {
        case .ollama:
            throw LocalAIError.invalidResponse
        case .lmStudio:
            let catalog: Catalog = try await request(.studioModels)
            ids = catalog.models.filter(\.isResidentStudioLLM).flatMap { $0.loaded_instances?.map(\.id) ?? [] }
        case .unsloth:
            guard credential != nil else { throw LocalAIError.credential }
            let catalog: ModelList = try await request(.models)
            try await requireInferenceOnlyKey()
            ids = catalog.data.filter(\.isResidentUnslothGGUF).compactMap(\.id)
        case .colibri:
            let catalog: ModelList = try await request(.models)
            guard catalog.data.count == 1, let model = catalog.data.first, model.isResidentColibriChat else {
                return []
            }
            ids = [model.id].compactMap { $0 }
        case .strata:
            let catalog: StrataCatalog = try await request(.models)
            guard catalog.object == "list" else { throw LocalAIError.invalidResponse }
            ids = catalog.data.filter(\.isLoadedNativeChat).compactMap(\.id)
        }
        let usable = ids.filter(provider.acceptsModelID)
        guard Set(usable).count == usable.count else { throw LocalAIError.invalidResponse }
        return usable.sorted()
    }

    func complete(model: String, instructions: String, input: String, structured: Bool) async throws -> String {
        guard provider.acceptsModelID(model), try await localModels().contains(model) else {
            throw LocalAIError.modelUnavailable
        }
        let body = ChatRequest(
            model: model,
            messages: [.init(role: "system", content: instructions), .init(role: "user", content: input)],
            max_tokens: limits.outputTokens,
            temperature: limits.generation.temperature,
            response_format: structured && provider == .lmStudio ? .init() : nil,
            enable_tools: provider == .unsloth ? false : nil,
            strata_mcp: provider == .strata ? false : nil
        )
        let result: ChatResponse = try await request(.chat, body: JSONEncoder().encode(body))
        guard result.model == model, result.remote_host?.isEmpty != false, result.remote_model?.isEmpty != false,
              result.choices.count == 1, let choice = result.choices.first, choice.finish_reason == "stop",
              choice.message.role == "assistant", choice.message.tool_calls?.isEmpty != false,
              choice.message.function_call == nil,
              let content = choice.message.content, !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw LocalAIError.invalidResponse
        }
        return content
    }

    private func requireInferenceOnlyKey() async throws {
        let reply = try await http.request(.unslothKeyScope, credential: credential)
        guard reply.code == 403,
              let denial = try? JSONDecoder().decode(ScopeDenial.self, from: reply.data),
              denial.detail.hasPrefix("This API key is inference only:") else {
            throw LocalAIError.inferenceKeyRequired
        }
    }

    private func request<T: Decodable>(_ route: LocalAIRoute, body: Data? = nil) async throws -> T {
        let response = try await http.request(route, body: body, credential: credential)
        if route == .chat, AIContextFailure.canReportContext(response.code), AIContextFailure.matches(response.data) {
            throw LocalAIError.contextExceeded
        }
        switch response.code {
        case 401, 403: throw LocalAIError.credential
        case 404 where route == .chat: throw LocalAIError.modelUnavailable
        case 500...599: throw LocalAIError.serverFailure
        default: break
        }
        guard response.code == 200,
              let value = try? JSONDecoder().decode(T.self, from: response.data) else {
            throw LocalAIError.invalidResponse
        }
        return value
    }

    private struct ScopeDenial: Decodable { let detail: String }
    private struct Catalog: Decodable { let models: [StudioModel] }
    private struct ModelList: Decodable { let data: [Model] }

    fileprivate protocol ModelOrigin {
        var remote_host: String? { get }
        var remote_model: String? { get }
        var remote: Bool? { get }
        var local: Bool? { get }
    }

    private struct StudioModel: Decodable, ModelOrigin {
        struct Instance: Decodable { let id: String }
        let type: String
        let format: String?
        let loaded_instances: [Instance]?
        let remote_host: String?
        let remote_model: String?
        let remote: Bool?
        let local: Bool?

        var isResidentStudioLLM: Bool {
            isLocal && type == "llm" && (format == "gguf" || format == "mlx")
        }
    }

    private struct Model: Decodable, ModelOrigin {
        let id: String?
        let object: String?
        let owned_by: String?
        let loaded: Bool?
        let task: String?
        let quant: String?
        let capabilities: [String]?
        let remote_host: String?
        let remote_model: String?
        let remote: Bool?
        let local: Bool?

        var isResidentUnslothGGUF: Bool {
            isLocal && object == "model" && owned_by == "unsloth-studio" && loaded == true
                && (task == nil || task == "text-generation")
                && quant.map { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } == true
        }

        var isResidentColibriChat: Bool {
            isLocal && object == "model" && capabilities?.contains("chat") == true
        }
    }

    private struct StrataCatalog: Decodable {
        struct Entry: Decodable, ModelOrigin {
            struct Status: Decodable { let value: String? }
            struct Architecture: Decodable {
                let input_modalities: [String]?
                let output_modalities: [String]?
            }

            let id: String?
            let object: String?
            let owned_by: String?
            let status: Status?
            let architecture: Architecture?
            let alias_of: String?
            let remote_host: String?
            let remote_model: String?
            let remote: Bool?
            let local: Bool?

            var isLoadedNativeChat: Bool {
                isLocal && object == "model" && owned_by == "strata" && alias_of == nil
                    && status?.value == "loaded"
                    && architecture?.input_modalities?.contains("text") == true
                    && architecture?.output_modalities?.contains("text") == true
            }
        }

        let object: String
        let data: [Entry]
    }

    private struct ChatRequest: Encodable {
        struct Message: Encodable { let role: String; let content: String }

        struct JSONFormat: Encodable {
            struct Definition: Encodable {
                struct Schema: Encodable {
                    struct TextArray: Encodable {
                        struct Item: Encodable { let type = "string" }
                        let type = "array"
                        let items = Item()
                    }
                    let type = "object"
                    let properties = ["fragments": TextArray()]
                    let required = ["fragments"]
                    let additionalProperties = false
                }
                let name = "corrections"
                let strict = true
                let schema = Schema()
            }

            let type = "json_schema"
            let json_schema = Definition()
        }

        let model: String
        let messages: [Message]
        let max_tokens: Int
        let temperature: Double
        let response_format: JSONFormat?
        let enable_tools: Bool?
        let strata_mcp: Bool?
        let stream = false
    }

    private struct ChatResponse: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable {
                struct ToolCall: Decodable {}
                let role: String
                let content: String?
                let tool_calls: [ToolCall]?
                let function_call: ToolCall?
            }
            let finish_reason: String
            let message: Message
        }
        let model: String
        let choices: [Choice]
        let remote_host: String?
        let remote_model: String?
    }
}


private extension CompatibleAIClient.ModelOrigin {
    var isLocal: Bool {
        remote != true && local != false && remote_host?.isEmpty != false && remote_model?.isEmpty != false
    }
}
