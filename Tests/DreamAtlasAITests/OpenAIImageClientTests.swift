@testable import DreamAtlasAI
import DreamAtlasCore
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

@Test func imageCatalogIntersectsTheLiveListWithSupportedModels() async throws {
    let client = OpenAIImageClient(key: "fixture-key", limits: .defaults, probeSeconds: 5) { request in
        #expect(request.url?.host == "api.openai.com")
        #expect(request.url?.path == "/v1/models")
        #expect(request.httpMethod == "GET")
        #expect(request.httpBody == nil)
        #expect(request.timeoutInterval == 5)
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer fixture-key")
        return (200, Data(#"{"data":[{"id":"gpt-image-2.6-flare"},{"id":"gpt-text"},{"id":"dall-e-3"},{"id":"gpt-image-unknown"},{"id":"gpt-image-2.6-flare"}]}"#.utf8))
    }
    #expect(try await client.availableModels() == ["gpt-image-2.6-flare"])
}

@Test(arguments: [0, 1, 2])
func imageRequestsUseOnlyTheApprovedPromptAndOrderedSanitizedPictures(count: Int) async throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: directory) }
    let original = try taggedImage()
    #expect(original.range(of: Data("private fixture metadata".utf8)) != nil)
    let photo = directory.appendingPathComponent("private-fixture-filename.png")
    try original.write(to: photo)
    let references = try (0..<count).map { index in
        var reference = try OpenAIImageReference.load(from: photo, limits: .defaults)
        reference.comment = index == 0 ? "A blue structure" : "A geometric headlight"
        return reference
    }
    let prepared = try OpenAIImageRequest(model: "gpt-image-2.6-flare", prompt: "Fictional shore", references: references,
                                          limits: .defaults, language: .english)
    let response = try JSONSerialization.data(withJSONObject: ["data": [["b64_json": original.base64EncodedString()]]])
    let client = OpenAIImageClient(key: "fixture-key", limits: .defaults, probeSeconds: 5) { request in
        #expect(request.url?.host == "api.openai.com")
        #expect(request.url?.path == (count == 0 ? "/v1/images/generations" : "/v1/images/edits"))
        #expect(request.httpMethod == "POST")
        #expect(request.timeoutInterval == Double(OpenAIImageLimits.defaults.timeoutSeconds))
        let body = try #require(request.httpBody)
        let payload = try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(payload["prompt"] as? String == prepared.prompt)
        #expect(payload["model"] as? String == prepared.model)
        #expect(payload["n"] as? Int == 1)
        #expect(payload["output_format"] as? String == "jpeg")
        #expect(payload["user"] == nil && payload["previous_request_id"] == nil)
        #expect(body.range(of: Data("private-fixture-filename".utf8)) == nil)
        if count == 0 {
            #expect(payload["images"] == nil && payload["store"] == nil)
            #expect(prepared.prompt == "Fictional shore")
        } else {
            #expect(payload["store"] as? Bool == false)
            #expect(prepared.prompt.contains("1. A blue structure"))
            #expect(prepared.prompt.contains("2. A geometric headlight") == (count == 2))
            let files = try #require(payload["images"] as? [[String: String]])
            #expect(files.count == count)
            for (file, reference) in zip(files, references) {
                let uri = try #require(file["image_url"])
                let prefix = "data:image/png;base64,"
                #expect(uri.hasPrefix(prefix))
                let sentImage = try #require(Data(base64Encoded: String(uri.dropFirst(prefix.count))))
                #expect(sentImage == reference.data)
                #expect(sentImage.range(of: Data("private fixture metadata".utf8)) == nil)
            }
        }
        return (200, response)
    }
    let image = try await client.generate(prepared, imageLimits: .defaults)
    #expect(image.data.range(of: Data("private fixture metadata".utf8)) == nil)
}

@Test func validatesImageRequestLimitsAndReportsTimeoutCancellationAndAccess() async throws {
    let model = "gpt-image-2.6-flare"
    let limits = OpenAIImageLimits.defaults
    #expect(throws: OpenAIImageInputError.emptyPrompt) {
        try OpenAIImageRequest(model: model, prompt: "  ", references: [], limits: limits, language: .english)
    }
    #expect(throws: OpenAIImageInputError.promptLimit) {
        try OpenAIImageRequest(model: model, prompt: String(repeating: "è", count: limits.promptBytes),
                               references: [], limits: limits, language: .italian)
    }
    #expect(throws: RemoteAIError.model) {
        try OpenAIImageRequest(model: "gpt-image-unverified", prompt: "Prompt", references: [], limits: limits, language: .english)
    }
    let request = try OpenAIImageRequest(model: model, prompt: "Synthetic", references: [], limits: limits, language: .english)
    for (status, error) in [(403, RemoteAIError.credential), (404, .model), (429, .rateLimited), (400, .rejected), (307, .unavailable)] {
        let client = OpenAIImageClient(key: "fixture-key", limits: limits, probeSeconds: 5) { _ in (status, Data()) }
        await #expect(throws: error) { try await client.generate(request, imageLimits: .defaults) }
    }
    let timeout = OpenAIImageClient(key: "fixture-key", limits: limits, probeSeconds: 5) { _ in throw URLError(.timedOut) }
    await #expect(throws: RemoteAIError.timedOut) { try await timeout.generate(request, imageLimits: .defaults) }
    let cancelled = OpenAIImageClient(key: "fixture-key", limits: limits, probeSeconds: 5) { _ in throw CancellationError() }
    await #expect(throws: CancellationError.self) { try await cancelled.generate(request, imageLimits: .defaults) }
    let malformed = OpenAIImageClient(key: "fixture-key", limits: limits, probeSeconds: 5) { _ in
        (200, Data(#"{"data":[{"url":"https://invalid.example/photo"}]}"#.utf8))
    }
    await #expect(throws: RemoteAIError.invalidResponse) { try await malformed.generate(request, imageLimits: .defaults) }
}

private func taggedImage() throws -> Data {
    let context = try #require(CGContext(data: nil, width: 20, height: 10, bitsPerComponent: 8, bytesPerRow: 0,
                                        space: CGColorSpaceCreateDeviceRGB(),
                                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
    context.setFillColor(red: 0.1, green: 0.2, blue: 0.5, alpha: 1)
    context.fill(CGRect(x: 0, y: 0, width: 20, height: 10))
    let image = try #require(context.makeImage())
    let data = NSMutableData()
    let destination = try #require(CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil))
    let properties = [kCGImagePropertyPNGDictionary: [kCGImagePropertyPNGComment: "private fixture metadata"]]
    CGImageDestinationAddImage(destination, image, properties as CFDictionary)
    try #require(CGImageDestinationFinalize(destination))
    return data as Data
}

@Test func refusesTooManyTooLargeOrOverdescribedReferencePhotos() throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
    try taggedImage().write(to: url)
    defer { try? FileManager.default.removeItem(at: url) }
    let model = "gpt-image-2.6-flare"
    let tiny = Data(#"{"referenceCount":1,"referenceBytes":1,"promptBytes":1000,"commentBytes":40,"responseBytes":4096,"timeoutSeconds":60,"size":"1024x1024","quality":"low"}"#.utf8)
    let limits = try JSONDecoder().decode(OpenAIImageLimits.self, from: tiny)
    var reference = try OpenAIImageReference.load(from: url, limits: .defaults)
    #expect(throws: OpenAIImageInputError.referenceCount) {
        try OpenAIImageRequest(model: model, prompt: "Synthetic", references: [reference, reference], limits: limits, language: .english)
    }
    #expect(throws: OpenAIImageInputError.referenceBytes) {
        try OpenAIImageRequest(model: model, prompt: "Synthetic", references: [reference], limits: limits, language: .english)
    }
    reference.comment = String(repeating: "a", count: OpenAIImageLimits.defaults.commentBytes + 1)
    #expect(throws: OpenAIImageInputError.commentLimit) {
        try OpenAIImageRequest(model: model, prompt: "Synthetic", references: [reference], limits: .defaults, language: .english)
    }
}
