import Foundation

extension RemoteAIProvider {
    func endpoint(model: String, generating: Bool) -> URL? {
        let path: String
        switch (self, generating) {
        case (.openAI, true), (.grok, true): path = "/v1/responses"
        case (.claude, true): path = "/v1/messages"
        case (.gemini, true): path = "/v1beta/models/\(model):generateContent"
        case (.gemini, false): path = "/v1beta/models/\(model)"
        case (.grok, false): path = "/v1/language-models/\(model)"
        default: path = "/v1/models/\(model)"
        }
        return URL(string: "https://\(host)\(path)")
    }

    func generationBody(model: String, instructions: String, input: String, maxTokens: Int, structured: Bool) throws -> Data {
        let fields: [String: Any]
        switch self {
        case .openAI, .grok:
            fields = ["model": model, "input": [["role": "system", "content": instructions], ["role": "user", "content": input]],
                      "max_output_tokens": maxTokens, "store": false, "tools": [] as [String]]
        case .gemini:
            var config: [String: Any] = ["maxOutputTokens": maxTokens]
            if structured { config["responseMimeType"] = "application/json" }
            fields = ["systemInstruction": ["parts": [["text": instructions]]],
                      "contents": [["role": "user", "parts": [["text": input]]]], "generationConfig": config]
        case .claude:
            fields = ["model": model, "system": instructions, "messages": [["role": "user", "content": input]],
                      "max_tokens": maxTokens]
        }
        return try JSONSerialization.data(withJSONObject: fields)
    }

    func generatedText(from data: Data) throws -> String {
        let text: String
        switch self {
        case .openAI, .grok:
            let response = try decode(ResponsesOutput.self, from: data)
            guard response.status == "completed",
                  response.output.allSatisfy({ ["reasoning", "message"].contains($0.type) })
            else { throw RemoteAIError.invalidResponse }
            let messages = response.output.filter { $0.type == "message" }
            guard !messages.isEmpty, messages.allSatisfy({ $0.role == "assistant" && $0.content?.allSatisfy { $0.type == "output_text" && $0.text != nil } == true })
            else { throw RemoteAIError.invalidResponse }
            text = messages.flatMap { $0.content ?? [] }.compactMap(\.text).joined()
        case .gemini:
            let response = try decode(GeminiOutput.self, from: data)
            guard let candidate = response.candidates?.first, candidate.finishReason == "STOP",
                  let parts = candidate.content?.parts, parts.allSatisfy({ $0.text != nil }) else { throw RemoteAIError.invalidResponse }
            text = parts.filter { $0.thought != true }.compactMap(\.text).joined()
        case .claude:
            let response = try decode(ClaudeOutput.self, from: data)
            guard response.role == "assistant", response.stop_reason == "end_turn",
                  response.content.allSatisfy({ ["text", "thinking", "redacted_thinking"].contains($0.type) })
            else { throw RemoteAIError.invalidResponse }
            text = response.content.filter { $0.type == "text" }.compactMap(\.text).joined()
        }
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw RemoteAIError.invalidResponse }
        return text
    }
}

private struct TypedText: Decodable {
    let type: String
    let text: String?
}

private struct ResponsesOutput: Decodable {
    struct Item: Decodable {
        let type: String
        let role: String?
        let content: [TypedText]?
    }
    let status: String
    let output: [Item]
}

private struct GeminiOutput: Decodable {
    struct Candidate: Decodable {
        struct Content: Decodable {
            struct Part: Decodable {
                let text: String?
                let thought: Bool?
            }
            let parts: [Part]
        }
        let finishReason: String?
        let content: Content?
    }
    let candidates: [Candidate]?
}

private struct ClaudeOutput: Decodable {
    let role: String
    let stop_reason: String?
    let content: [TypedText]
}
