import DreamAtlasCore
import Foundation

package enum OllamaError: Error, Equatable {
    case unavailable, timedOut, cloudActive, cloudStatusUnavailable, modelUnavailable, invalidResponse
    case insufficientMemory, serverFailure
    case emptyStory, storyTooLong, storyChanged
}

package struct OllamaClient: Sendable {
    package let port: Int
    let limits: OllamaLimits
    private let send: OllamaTransport.Sender

    package init(port: Int, limits: OllamaLimits) {
        self.init(port: port, limits: limits, send: OllamaTransport(limits: limits).send)
    }

    init(port: Int, limits: OllamaLimits, send: @escaping OllamaTransport.Sender) {
        self.port = port
        self.limits = limits
        self.send = send
    }

    package static func validModelName(_ name: String) -> Bool {
        let lower = name.lowercased()
        return (1...180).contains(name.utf8.count)
            && name.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || "-_.:/".contains($0)) }
            && !lower.contains("://") && !lower.contains("..")
            && !lower.contains("-cloud") && !lower.contains(":cloud") && !lower.hasPrefix("/")
    }

    package func localModels() async throws -> [String] {
        try await requireCloudDisabled()
        let response: ModelList = try await request(.tags)
        return Set(response.models.filter(\.isLocal).map(\.name).filter(Self.validModelName)).sorted()
    }

    func complete(model: String, instructions: String, input: String, structured: Bool) async throws -> String {
        guard Self.validModelName(model) else { throw OllamaError.modelUnavailable }
        guard try await localModels().contains(model) else { throw OllamaError.modelUnavailable }
        let info: ModelInfo = try await request(.show, body: JSONEncoder().encode(ModelQuery(model: model)))
        guard info.isLocal, info.capabilities.contains("completion") else { throw OllamaError.modelUnavailable }

        let requestBody = ChatRequest(model: model, messages: [
            .init(role: "system", content: instructions),
            .init(role: "user", content: input)
        ], format: structured ? "json" : nil,
        options: .init(num_predict: limits.outputTokens, temperature: 0))
        let body = try JSONEncoder().encode(requestBody)
        try await requireCloudDisabled()
        let result: ChatResponse = try await request(.chat, body: body)
        guard result.isLocal, result.model == model, result.done, result.done_reason == "stop",
              result.message.role == "assistant", result.message.tool_calls?.isEmpty != false,
              !result.message.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw OllamaError.invalidResponse
        }
        return result.message.content
    }

    private func requireCloudDisabled() async throws {
        let status: Status
        do {
            status = try await request(.status)
        } catch OllamaError.invalidResponse {
            throw OllamaError.cloudStatusUnavailable
        }
        guard status.cloud.disabled else { throw OllamaError.cloudActive }
    }

    private enum Route: String {
        case status, tags, show, chat
    }

    private func request<T: Decodable>(_ route: Route, body: Data? = nil) async throws -> T {
        try Task.checkCancellation()
        guard OllamaLimits.validPort(port),
              let url = URL(string: "http://127.0.0.1:\(port)/api/\(route.rawValue)") else { throw OllamaError.unavailable }
        let seconds = route == .chat ? limits.generationSeconds : limits.probeSeconds
        var request = URLRequest(url: url, timeoutInterval: Double(seconds))
        if let body {
            request.httpMethod = "POST"
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let response: OllamaResponse
        do {
            response = try await send(request)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as OllamaError {
            throw error
        } catch {
            try Task.checkCancellation()
            if (error as? URLError)?.code == .timedOut { throw OllamaError.timedOut }
            throw OllamaError.unavailable
        }
        try Task.checkCancellation()
        if response.code == 404 && (route == .show || route == .chat) { throw OllamaError.modelUnavailable }
        if (500...599).contains(response.code) {
            if route == .chat, response.data.count <= limits.responseBytes,
               let failure = try? JSONDecoder().decode(ServerFailure.self, from: response.data),
               failure.isModelMemoryError {
                throw OllamaError.insufficientMemory
            }
            throw OllamaError.serverFailure
        }
        guard response.code == 200, response.data.count <= limits.responseBytes,
              let value = try? JSONDecoder().decode(T.self, from: response.data) else {
            throw OllamaError.invalidResponse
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
        struct Options: Encodable { let num_predict: Int; let temperature: Double }
        let model: String
        let messages: [Message]
        let format: String?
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
