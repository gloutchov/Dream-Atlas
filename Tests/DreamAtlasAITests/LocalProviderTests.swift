import DreamAtlasCore
@testable import DreamAtlasAI
import Foundation
import Testing

private let fixtureKey = "fixture-local-key"
private let fixtureModel = "sample/chat@local"

@Test(arguments: [LocalAIProvider.lmStudio, .unsloth, .colibri])
func localProvidersDiscoverModelsAndRunBothActions(_ provider: LocalAIProvider) async throws {
    let mock = CompatibleServer(provider: provider)
    let port = LocalAILimits.defaults.port(for: provider)
    let client = CompatibleAIClient(provider: provider, port: port, limits: .defaults, credential: fixtureKey,
                                    send: { try await mock.send($0) })
    let assistant = DreamAssistance(client: client)
    #expect(try await client.localModels() == [fixtureModel])

    let source = StoryDocument(runs: [
        .text("I was their.", StoryStyle()),
        .note(StoryNote(text: "Private synthetic note"))
    ])
    let correction = try await assistant.run(.correction, story: source, model: fixtureModel, language: .english)
    guard case let .correction(revised) = correction else { Issue.record("Expected correction"); return }
    #expect(revised.plainText == "I was there.")
    #expect(revised.notes == source.notes)
    let reflection = try await assistant.run(.reflection, story: source, model: fixtureModel, language: .english)
    guard case let .reflection(prompts) = reflection else { Issue.record("Expected reflection"); return }
    #expect(prompts == "What did the place feel like?")

    let requests = await mock.requests
    #expect(requests.allSatisfy {
        $0.url?.scheme == "http" && $0.url?.host == "127.0.0.1" && $0.url?.port == port
            && $0.value(forHTTPHeaderField: "Authorization") == "Bearer " + fixtureKey
    })
    let generations = requests.filter { $0.url?.path == "/v1/chat/completions" }
    #expect(generations.count == 2)
    for (index, request) in generations.enumerated() {
        let data = try #require(request.httpBody)
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(request.httpMethod == "POST")
        #expect(request.timeoutInterval == 120)
        #expect(object["model"] as? String == fixtureModel)
        #expect(object["stream"] as? Bool == false)
        #expect(object["max_tokens"] as? Int == 2048)
        #expect(object["tools"] == nil && object["integrations"] == nil)
        #expect((object["response_format"] != nil) == (provider == .lmStudio && index == 0))
        #expect((object["enable_tools"] as? Bool) == (provider == .unsloth ? false : nil))
        #expect(!String(decoding: data, as: UTF8.self).contains("Private synthetic note"))
    }
    #expect(requests.filter { $0.url?.path == "/api/auth/api-keys" }.count == (provider == .unsloth ? 3 : 0))
}

@Test(arguments: [LocalAIProvider.lmStudio, .unsloth, .colibri])
func modelIsRecheckedBeforeSendingStory(_ provider: LocalAIProvider) async throws {
    let mock = CompatibleServer(provider: provider, mode: .remote)
    let client = CompatibleAIClient(provider: provider, port: 43210, limits: .defaults, credential: fixtureKey,
                                    send: { try await mock.send($0) })
    #expect(try await client.localModels().isEmpty)
    await #expect(throws: LocalAIError.modelUnavailable) {
        try await client.complete(model: fixtureModel, instructions: "Test", input: "Synthetic only", structured: false)
    }
    #expect(await mock.requests.allSatisfy { $0.httpBody == nil })
}

@Test func refusesUnverifiedUnslothPermissionsBeforeGeneration() async throws {
    for mode in [CompatibleServer.Mode.adminKey, .ambiguousScope] {
        let mock = CompatibleServer(provider: .unsloth, mode: mode)
        let client = CompatibleAIClient(provider: .unsloth, port: 8888, limits: .defaults, credential: fixtureKey,
                                        send: { try await mock.send($0) })
        await #expect(throws: LocalAIError.inferenceKeyRequired) {
            try await client.complete(model: fixtureModel, instructions: "Test", input: "Synthetic only", structured: false)
        }
        #expect(await mock.requests.allSatisfy { $0.httpBody == nil })
    }
}

@Test func rejectsMissingCredentialsAndInvalidEndpointBeforeNetworking() async throws {
    let mock = CompatibleServer(provider: .unsloth)
    let missing = CompatibleAIClient(provider: .unsloth, port: 8888, limits: .defaults, credential: nil,
                                     send: { try await mock.send($0) })
    await #expect(throws: LocalAIError.credential) { try await missing.localModels() }
    let invalid = CompatibleAIClient(provider: .lmStudio, port: 65_536, limits: .defaults, credential: nil,
                                     send: { try await mock.send($0) })
    await #expect(throws: LocalAIError.unavailable) { try await invalid.localModels() }
    let malformed = CompatibleAIClient(provider: .colibri, port: 8000, limits: .defaults, credential: "bad\r\nheader",
                                       send: { try await mock.send($0) })
    await #expect(throws: LocalAIError.credential) { try await malformed.localModels() }
    #expect(await mock.requests.isEmpty)
}

@Test(arguments: [CompatibleServer.Mode.toolCall, .differentModel, .incomplete])
private func rejectsUnexpectedCompatibleResults(_ mode: CompatibleServer.Mode) async throws {
    let mock = CompatibleServer(provider: .colibri, mode: mode)
    let client = CompatibleAIClient(provider: .colibri, port: 8000, limits: .defaults, credential: nil,
                                    send: { try await mock.send($0) })
    await #expect(throws: LocalAIError.invalidResponse) {
        try await client.complete(model: fixtureModel, instructions: "Test", input: "Synthetic only", structured: false)
    }
    #expect(await mock.requests.allSatisfy { $0.value(forHTTPHeaderField: "Authorization") == nil })
}

private actor CompatibleServer {
    enum Mode: Sendable { case normal, remote, adminKey, ambiguousScope, toolCall, differentModel, incomplete }
    let provider: LocalAIProvider
    let mode: Mode
    private(set) var requests: [URLRequest] = []

    init(provider: LocalAIProvider, mode: Mode = .normal) {
        self.provider = provider
        self.mode = mode
    }

    func send(_ request: URLRequest) throws -> LocalAIResponse {
        requests.append(request)
        switch request.url?.path {
        case "/api/v1/models":
            let candidates: [[String: Any]] = [
                ["type": "llm", "format": "gguf", "remote": mode == .remote, "capabilities": ["vision": true],
                 "loaded_instances": [["id": fixtureModel]]],
                ["type": "embedding", "format": "gguf", "loaded_instances": [["id": "embedding"]]],
                ["type": "llm", "format": "gguf", "loaded_instances": []]
            ]
            return try response(["models": candidates])
        case "/v1/models":
            var item: [String: Any] = ["object": "model", "id": fixtureModel, "remote": mode == .remote]
            if provider == .colibri {
                item["capabilities"] = ["chat"]
                return try response(["data": [item]])
            }
            item["owned_by"] = "unsloth-studio"
            item["task"] = "text-generation"
            item["quant"] = "Q4_K_M"
            item["loaded"] = true
            return try response(["data": [item,
                                          ["object": "model", "id": "not-loaded", "loaded": false,
                                           "owned_by": "unsloth-studio", "quant": "Q4_K_M"]]])
        case "/api/auth/api-keys":
            if mode == .adminKey { return try response([]) }
            let detail = mode == .ambiguousScope ? "Permission denied" : "This API key is inference only: fixture"
            return try response(["detail": detail], code: 403)
        case "/v1/chat/completions":
            let body = try #require(request.httpBody)
            let corrected = String(decoding: body, as: UTF8.self).contains("fragments")
            let content = corrected ? #"{"fragments":["I was there."]}"# : "What did the place feel like?"
            var message: [String: Any] = ["role": "assistant", "content": content]
            if mode == .toolCall { message["tool_calls"] = [["id": "fixture"]] }
            let choice: [String: Any] = ["finish_reason": mode == .incomplete ? "length" : "stop", "message": message]
            return try response(["model": mode == .differentModel ? "other" : fixtureModel, "choices": [choice]])
        default:
            return LocalAIResponse(code: 404, data: Data())
        }
    }

    private func response(_ value: Any, code: Int = 200) throws -> LocalAIResponse {
        LocalAIResponse(code: code, data: try JSONSerialization.data(withJSONObject: value))
    }
}
