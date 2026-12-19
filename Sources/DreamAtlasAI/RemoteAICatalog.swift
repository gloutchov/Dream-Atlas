import Foundation

extension RemoteAIProvider {
    func catalogURL(cursor: String?) -> URL? {
        var url = URLComponents()
        url.scheme = "https"
        url.host = host
        switch self {
        case .openAI: url.path = "/v1/models"
        case .grok: url.path = "/v1/language-models"
        case .gemini:
            url.path = "/v1beta/models"
            if let cursor { url.queryItems = [URLQueryItem(name: "pageToken", value: cursor)] }
        case .claude:
            url.path = "/v1/models"
            if let cursor { url.queryItems = [URLQueryItem(name: "after_id", value: cursor)] }
        }
        url.percentEncodedQuery = url.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        return url.url
    }

    func catalogPage(from data: Data) throws -> (models: [String], cursor: String?) {
        switch self {
        case .openAI:
            let page = try decode(OpenAIModelList.self, from: data)
            return (page.data.map(\.id).filter(Self.isTextCandidate), nil)
        case .grok:
            let page = try decode(GrokModelList.self, from: data)
            let models = page.models.filter { $0.input_modalities.contains("text") && $0.output_modalities.contains("text") }
            return (models.flatMap { [$0.id] + ($0.aliases ?? []) }, nil)
        case .gemini:
            let page = try decode(GeminiModelList.self, from: data)
            let models = (page.models ?? []).compactMap { model -> String? in
                guard model.name.hasPrefix("models/"), model.supportedGenerationMethods?.contains("generateContent") == true
                else { return nil }
                return String(model.name.dropFirst("models/".count))
            }
            return (models.filter(Self.isTextCandidate), page.nextPageToken)
        case .claude:
            let page = try decode(ClaudeModelList.self, from: data)
            if page.has_more == true, page.last_id?.isEmpty != false { throw RemoteAIError.invalidResponse }
            return (page.data.filter { $0.lifecycle != "retired" }.map(\.id), page.has_more == true ? page.last_id : nil)
        }
    }

    // These catalogs do not consistently expose modalities. Exclude named non-text families.
    private static func isTextCandidate(_ id: String) -> Bool {
        let otherFamilies: Set<Substring> = ["audio", "dall", "embedding", "image", "live", "moderation",
                                            "realtime", "search", "sora", "transcribe", "tts", "veo", "whisper"]
        let fields = id.lowercased().split(separator: ":")
        let base = fields.first == "ft" && fields.count > 1 ? fields[1] : Substring(id.lowercased())
        return otherFamilies.isDisjoint(with: base.split(separator: "-"))
    }
}

private struct OpenAIModelList: Decodable {
    struct Model: Decodable { let id: String }
    let data: [Model]
}

private struct GrokModelList: Decodable {
    struct Model: Decodable {
        let id: String
        let input_modalities: [String]
        let output_modalities: [String]
        let aliases: [String]?
    }
    let models: [Model]
}

private struct GeminiModelList: Decodable {
    struct Model: Decodable {
        let name: String
        let supportedGenerationMethods: [String]?
    }
    let models: [Model]?
    let nextPageToken: String?
}

private struct ClaudeModelList: Decodable {
    struct Model: Decodable {
        let id: String
        let lifecycle: String?
    }
    let data: [Model]
    let has_more: Bool?
    let last_id: String?
}
