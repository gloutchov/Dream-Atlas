import DreamAtlasCore
import Foundation

package enum LocalAIError: Error, Equatable {
    case unavailable, timedOut, cloudActive, cloudStatusUnavailable, modelUnavailable, invalidResponse
    case insufficientMemory, serverFailure, credential, keychain, inferenceKeyRequired
    case emptyStory, storyTooLong, storyChanged, interpretationSaveFailed, contextExceeded
    case inputTooLong(bytes: Int, limit: Int)
    case tooManyFragments(count: Int, limit: Int)
}

package enum DreamAIOutput: Sendable { case text, corrections, wiki }

package protocol DreamAIClient: Sendable {
    var limits: LocalAILimits { get }
    func complete(model: String, instructions: String, input: String, output: DreamAIOutput) async throws -> String
}

package protocol LocalAIModelClient: DreamAIClient {
    func localModels() async throws -> [String]
}

package enum LocalAIClient {
    package static func make(provider: LocalAIProvider, port: Int, limits: LocalAILimits,
                             credential: String?) -> any LocalAIModelClient {
        switch provider {
        case .ollama: OllamaClient(port: port, limits: limits)
        case .lmStudio, .unsloth, .colibri, .strata:
            CompatibleAIClient(provider: provider, port: port, limits: limits, credential: credential,
                               send: LocalAITransport(limits: limits).send)
        }
    }

    package static func validCredential(_ value: String) -> Bool {
        (1...512).contains(value.utf8.count)
            && value.utf8.allSatisfy { (33...126).contains($0) }
    }
}

enum LocalAIRoute: String {
    case ollamaStatus = "/api/status"
    case ollamaTags = "/api/tags"
    case ollamaShow = "/api/show"
    case ollamaChat = "/api/chat"
    case studioModels = "/api/v1/models"
    case models = "/v1/models"
    case chat = "/v1/chat/completions"
    case unslothKeyScope = "/api/auth/api-keys"

    var generatesText: Bool { self == .ollamaChat || self == .chat }
}

struct LocalAIHTTP: Sendable {
    let port: Int
    let limits: LocalAILimits
    let send: LocalAITransport.Sender

    func request(_ route: LocalAIRoute, body: Data? = nil, credential: String? = nil) async throws -> LocalAIResponse {
        try Task.checkCancellation()
        guard LocalAILimits.validPort(port),
              let url = URL(string: "http://127.0.0.1:\(port)\(route.rawValue)") else { throw LocalAIError.unavailable }
        let seconds = route.generatesText ? limits.generationSeconds : limits.probeSeconds
        var request = URLRequest(url: url, timeoutInterval: Double(seconds))
        if let credential {
            guard LocalAIClient.validCredential(credential) else { throw LocalAIError.credential }
            request.setValue("Bearer \(credential)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.httpMethod = "POST"
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let response: LocalAIResponse
        do {
            response = try await send(request)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as LocalAIError {
            throw error
        } catch {
            try Task.checkCancellation()
            if (error as? URLError)?.code == .timedOut { throw LocalAIError.timedOut }
            throw LocalAIError.unavailable
        }
        try Task.checkCancellation()
        guard response.data.count <= limits.responseBytes else { throw LocalAIError.invalidResponse }
        return response
    }
}
