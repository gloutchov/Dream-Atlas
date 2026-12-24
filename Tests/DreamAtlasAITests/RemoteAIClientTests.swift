@testable import DreamAtlasAI
import DreamAtlasCore
import Foundation
import Testing

@Test(arguments: RemoteAIProvider.allCases)
func loadsModelCatalogAndSendsOnlyPreparedText(_ provider: RemoteAIProvider) async throws {
    let input = "Synthetic selected text"
    let note = StoryNote(text: "Synthetic note excluded")
    let story = StoryDocument(runs: [.text(input, StoryStyle()), .note(note), .image(UUID())])
    let prepared = try DreamAssistance.prepare(.reflection, story: story, limits: .defaults, language: .english)
    #expect(prepared.previewText == input)
    let client = RemoteAIClient(provider: provider, key: "fixture-key", workspace: provider == .claude ? "wrkspc_fixture" : nil,
                                limits: .defaults) { request in
        #expect(request.url?.scheme == "https")
        #expect(request.url?.query == nil)
        #expect(request.url?.host == expectedHost(provider))
        switch provider {
        case .openAI, .grok:
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer fixture-key")
            #expect(request.value(forHTTPHeaderField: "x-api-key") == nil)
        case .gemini:
            #expect(request.value(forHTTPHeaderField: "x-goog-api-key") == "fixture-key")
            #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
        case .claude:
            #expect(request.value(forHTTPHeaderField: "x-api-key") == "fixture-key")
            #expect(request.value(forHTTPHeaderField: "anthropic-workspace-id") == "wrkspc_fixture")
            #expect(request.value(forHTTPHeaderField: "anthropic-version") == "2026-10-21")
        }
        if request.httpMethod == "GET" {
            #expect(request.httpBody == nil)
            let path: String
            let json: String
            switch provider {
            case .openAI, .claude:
                (path, json) = ("/v1/models", #"{"data":[{"id":"test-model"}]}"#)
            case .grok:
                (path, json) = ("/v1/language-models", #"{"models":[{"id":"test-model","input_modalities":["text"],"output_modalities":["text"]}]}"#)
            case .gemini:
                (path, json) = ("/v1beta/models", #"{"models":[{"name":"models/test-model","supportedGenerationMethods":["generateContent"]}]}"#)
            }
            #expect(request.url?.path == path)
            return (200, Data(json.utf8))
        }
        #expect(request.httpMethod == "POST")
        let body = try #require(request.httpBody)
        let rawBody = String(decoding: body, as: UTF8.self)
        #expect(!rawBody.contains("Synthetic note excluded"))
        #expect(!rawBody.contains("fixture-key"))
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        let text: String?
        let response: String
        switch provider {
        case .openAI, .grok:
            #expect(request.url?.path == "/v1/responses")
            #expect(json["model"] as? String == "test-model")
            #expect(json["store"] as? Bool == false)
            #expect(json["max_output_tokens"] as? Int == LocalAILimits.defaults.outputTokens)
            #expect((json["tools"] as? [String])?.isEmpty == true)
            text = (json["input"] as? [[String: String]])?.last?["content"]
            response = #"{"status":"completed","output":[{"type":"reasoning"},{"type":"message","role":"assistant","content":[{"type":"output_text","text":"Synthetic reflection"}]}]}"#
        case .gemini:
            #expect(request.url?.path == "/v1beta/models/test-model:generateContent")
            #expect(json["tools"] == nil)
            let content = (json["contents"] as? [[String: Any]])?.first
            text = (content?["parts"] as? [[String: String]])?.first?["text"]
            response = #"{"candidates":[{"finishReason":"STOP","content":{"parts":[{"text":"Excluded reasoning","thought":true},{"text":"Synthetic reflection"}]}}]}"#
        case .claude:
            #expect(request.url?.path == "/v1/messages")
            #expect(json["model"] as? String == "test-model")
            #expect(json["max_tokens"] as? Int == LocalAILimits.defaults.outputTokens)
            #expect(json["tools"] == nil)
            text = (json["messages"] as? [[String: String]])?.first?["content"]
            response = #"{"role":"assistant","stop_reason":"end_turn","content":[{"type":"thinking","thinking":"Excluded reasoning"},{"type":"text","text":"Synthetic reflection"}]}"#
        }
        let userContent = try #require(text)
        let payload = try #require(try JSONSerialization.jsonObject(with: Data(userContent.utf8)) as? [String: String])
        #expect(payload == ["story": input])
        return (200, Data(response.utf8))
    }
    #expect(try await client.availableModels() == ["test-model"])
    let result = try await DreamAssistance(client: client).run(prepared, model: "test-model")
    guard case let .reflection(content) = result else { Issue.record("Expected reflection"); return }
    #expect(content == "Synthetic reflection")
}

@Test(arguments: [(401, RemoteAIError.credential), (403, .credential), (404, .model), (429, .rateLimited),
                  (307, .unavailable), (500, .unavailable)])
func mapsRemoteErrorsWithoutUsingProviderResponse(status: Int, expected: RemoteAIError) async {
    let client = RemoteAIClient(provider: .openAI, key: "fixture-key", limits: .defaults) { _ in
        (status, Data("Synthetic private provider response".utf8))
    }
    await #expect(throws: expected) {
        try await client.complete(model: "test-model", instructions: "test", input: "test", structured: false)
    }
}

@Test(arguments: ["..", "model/../other", "model?apikey=x", "model%2fother", "model\nother"])
func rejectsUnsafeModelIdentifiersBeforeSending(_ model: String) async {
    let client = RemoteAIClient(provider: .gemini, key: "fixture-key", limits: .defaults) { _ in
        Issue.record("A rejected request reached the transport")
        return (200, Data())
    }
    await #expect(throws: RemoteAIError.model) { try await client.complete(model: model, instructions: "test", input: "test", structured: false) }
}

@Test func rejectsMalformedCredentialsBeforeSending() async {
    let client = RemoteAIClient(provider: .openAI, key: "fixture-key\nother", limits: .defaults) { _ in
        Issue.record("A rejected credential reached the transport")
        return (200, Data())
    }
    await #expect(throws: RemoteAIError.credential) { try await client.availableModels() }
}

@Test(arguments: [(RemoteAIProvider.openAI, #"{"status":"incomplete","output":[]}"#),
                  (.grok, #"{"status":"completed","output":[{"type":"function_call"}]}"#),
                  (.gemini, #"{"candidates":[{"finishReason":"MAX_TOKENS","content":{"parts":[{"text":"Partial"}]}}]}"#),
                  (.claude, #"{"role":"assistant","stop_reason":"max_tokens","content":[{"type":"text","text":"Partial"}]}"#)])
func rejectsIncompleteOrActionResponses(provider: RemoteAIProvider, response: String) async {
    let client = RemoteAIClient(provider: provider, key: "fixture-key", limits: .defaults) { _ in (200, Data(response.utf8)) }
    await #expect(throws: RemoteAIError.invalidResponse) {
        try await client.complete(model: "test-model", instructions: "test", input: "test", structured: true)
    }
}

@Test func rejectsAnOversizedRemoteResponse() async {
    let client = RemoteAIClient(provider: .grok, key: "fixture-key", limits: .defaults) { _ in
        (200, Data(repeating: 65, count: LocalAILimits.defaults.responseBytes + 1))
    }
    await #expect(throws: RemoteAIError.invalidResponse) {
        try await client.complete(model: "test-model", instructions: "test", input: "test", structured: true)
    }
}

private func expectedHost(_ provider: RemoteAIProvider) -> String {
    switch provider {
    case .openAI: "api.openai.com"
    case .grok: "api.grok.com"
    case .gemini: "generativelanguage.googleapis.com"
    case .claude: "api.anthropic.com"
    }
}

@Test(arguments: RemoteAIProvider.allCases)
func appliesRemoteCorrectionAndDecodesInterpretation(provider: RemoteAIProvider) async throws {
    let style = StoryStyle()
    let original = StoryDocument(runs: [.text("A synthetik dream", style)])
    let longText = String(repeating: "Synthetic journal text. ", count: 300)
    let longStory = StoryDocument(runs: [.text(longText, style)])
    let limits = LocalAILimits.defaults.applying(storyBytes: 12_000)
    let client = RemoteAIClient(provider: provider, key: "fixture-key", limits: limits) { request in
        let body = try #require(request.httpBody)
        let requestText = String(decoding: body, as: UTF8.self)
        let correction = requestText.contains("fragments")
        if !correction { #expect(requestText.contains(longText)) }
        let text = correction ? #"{"fragments":["A synthetic dream"]}"#
                              : #"{"interpretation":"The setting may suggest a transition.","tags":["change"]}"#
        let envelope: [String: Any]
        switch provider {
        case .openAI, .grok:
            envelope = ["status": "completed", "output": [["type": "message", "role": "assistant",
                                                            "content": [["type": "output_text", "text": text]]]]]
        case .claude:
            envelope = ["role": "assistant", "stop_reason": "end_turn", "content": [["type": "text", "text": text]]]
        case .gemini:
            envelope = ["candidates": [["finishReason": "STOP", "content": ["parts": [["text": text]]]]]]
        }
        return (200, try JSONSerialization.data(withJSONObject: envelope))
    }
    let assistance = DreamAssistance(client: client)
    let correction = try await assistance.run(.correction, story: original, model: "test-model", language: .english)
    guard case let .correction(revised) = correction else { Issue.record("Expected correction"); return }
    #expect(revised.runs == [.text("A synthetic dream", style)])
    let interpretation = try await assistance.run(.interpretation, story: longStory, model: "test-model", language: .english)
    guard case let .interpretation(content) = interpretation else { Issue.record("Expected interpretation"); return }
    #expect(content.tags == ["change"])
}

@Test func reportsRemoteContextFailureWithoutExposingTheProviderMessage() async {
    let client = RemoteAIClient(provider: .openAI, key: "fixture-key", limits: .defaults) { _ in
        (400, Data(#"{"error":{"code":"context_length_exceeded","message":"Provider fixture details"}}"#.utf8))
    }
    await #expect(throws: RemoteAIError.contextExceeded) {
        try await client.complete(model: "test-model", instructions: "Fixture", input: "Synthetic", structured: false)
    }
}

@Test func propagatesRemoteCancellation() async {
    let client = RemoteAIClient(provider: .claude, key: "fixture-key", limits: .defaults) { _ in throw CancellationError() }
    await #expect(throws: CancellationError.self) {
        try await client.complete(model: "test-model", instructions: "test", input: "test", structured: false)
    }
}

@Test func listsTheGPTModelsReturnedByTheAccountInsteadOfUsingFixedNames() async throws {
    let client = RemoteAIClient(provider: .openAI, key: "fixture-key", limits: .defaults) { request in
        #expect(request.url?.absoluteString == "https://api.openai.com/v1/models")
        #expect(request.httpMethod == "GET")
        #expect(request.httpBody == nil)
        return (200, Data(#"{"data":[{"id":"gpt-6-luna"},{"id":"gpt-6.1-terra"},{"id":"gpt-6.2-sol"},{"id":"gpt-6.3-astra"},{"id":"gpt-6.2-sol"},{"id":"gpt-image-2"},{"id":"gpt-realtime"},{"id":"ft:gpt-6-luna:org:synthetic-image:id"}]}"#.utf8))
    }
    #expect(try await client.availableModels() == ["ft:gpt-6-luna:org:synthetic-image:id", "gpt-6-luna", "gpt-6.1-terra", "gpt-6.2-sol", "gpt-6.3-astra"])
}

@Test(arguments: [RemoteAIProvider.gemini, .claude])
func followsCatalogPagesOnTheSameHost(provider: RemoteAIProvider) async throws {
    let client = RemoteAIClient(provider: provider, key: "fixture-key", limits: .defaults) { request in
        let url = try #require(request.url)
        #expect(url.host == expectedHost(provider))
        #expect(request.httpMethod == "GET")
        #expect(request.httpBody == nil)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let result: String
        if provider == .gemini {
            #expect(url.path == "/v1beta/models")
            if components.queryItems == nil {
                result = #"{"models":[{"name":"models/gemini-fixture","supportedGenerationMethods":["generateContent"]},{"name":"models/gemini-embedding","supportedGenerationMethods":["embedContent"]}],"nextPageToken":"a+b&c=/"}"#
            } else {
                #expect(components.queryItems == [URLQueryItem(name: "pageToken", value: "a+b&c=/")])
                #expect(components.percentEncodedQuery?.contains("%2B") == true)
                result = #"{"models":[{"name":"models/gemini-next","supportedGenerationMethods":["generateContent"]}]}"#
            }
        } else {
            #expect(url.path == "/v1/models")
            if components.queryItems == nil {
                result = #"{"data":[{"id":"claude-fixture"},{"id":"claude-retired","lifecycle":"retired"}],"has_more":true,"last_id":"claude-retired"}"#
            } else {
                #expect(components.queryItems == [URLQueryItem(name: "after_id", value: "claude-retired")])
                result = #"{"data":[{"id":"claude-next"}],"has_more":false}"#
            }
        }
        return (200, Data(result.utf8))
    }
    let prefix = provider.rawValue
    #expect(try await client.availableModels() == ["\(prefix)-fixture", "\(prefix)-next"])
}

@Test func rejectsACatalogThatRepeatsItsPageCursor() async {
    let client = RemoteAIClient(provider: .gemini, key: "fixture-key", limits: .defaults) { _ in
        (200, Data(#"{"models":[],"nextPageToken":"repeat"}"#.utf8))
    }
    await #expect(throws: RemoteAIError.invalidResponse) { try await client.availableModels() }
}
