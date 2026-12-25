import DreamAtlasCore
import Foundation

package struct OpenAIImageClient: Sendable {
    typealias Sender = @Sendable (URLRequest) async throws -> (Int, Data)

    package static let host = RemoteAIProvider.openAI.host
    private static let supportedModels: Set<String> = [
        "gpt-image-2.6-sunburst", "gpt-image-2.6-flare",
        "gpt-image-2.5-sunburst", "gpt-image-2.5-flare",
        "gpt-image-2.5-sunburst-2026-09-08", "gpt-image-2.5-flare-2026-09-08"
    ]

    private let key: String
    private let limits: OpenAIImageLimits
    private let probeSeconds: Int
    private let send: Sender

    package init(key: String, limits: OpenAIImageLimits, probeSeconds: Int) {
        let transport = RemoteAITransport(responseBytes: limits.responseBytes)
        self.init(key: key, limits: limits, probeSeconds: probeSeconds, send: transport.send)
    }

    init(key: String, limits: OpenAIImageLimits, probeSeconds: Int, send: @escaping Sender) {
        self.key = key
        self.limits = limits
        self.probeSeconds = probeSeconds
        self.send = send
    }

    package static func supports(_ model: String) -> Bool { supportedModels.contains(model) }

    package func availableModels() async throws -> [String] {
        let data = try await request(path: "/v1/models")
        let models = try decode(OpenAIModelList.self, from: data).data.map(\.id)
        return Set(models.filter(Self.supports)).sorted(by: >)
    }

    package func generate(_ prepared: OpenAIImageRequest, imageLimits: ImageLimits) async throws -> DreamImage {
        try Task.checkCancellation()
        let edits = !prepared.references.isEmpty
        let payload = Payload(model: prepared.model, prompt: prepared.prompt, size: limits.size, quality: limits.quality,
                              images: edits ? prepared.references.map { .init(image_url: $0.dataURL) } : nil,
                              store: edits ? false : nil)
        let data = try await request(path: edits ? "/v1/images/edits" : "/v1/images/generations",
                                     body: JSONEncoder().encode(payload))
        let results = try decode(Result.self, from: data).data
        guard results.count == 1, let encoded = results.first?.b64_json,
              encoded.utf8.count <= ((imageLimits.bytes + 2) / 3) * 4,
              let pixels = Data(base64Encoded: encoded), pixels.count <= imageLimits.bytes else {
            throw RemoteAIError.invalidResponse
        }
        try Task.checkCancellation()
        let image = try DreamImageImporter.convert(pixels, limits: imageLimits)
        try Task.checkCancellation()
        return image
    }

    private func request(path: String, body: Data? = nil) async throws -> Data {
        try Task.checkCancellation()
        guard LocalAIClient.validCredential(key) else { throw RemoteAIError.credential }
        guard let url = URL(string: "https://\(Self.host)\(path)") else { throw RemoteAIError.unavailable }
        var request = URLRequest(url: url, timeoutInterval: Double(body == nil ? probeSeconds : limits.timeoutSeconds))
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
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

    private struct Payload: Encodable {
        struct Reference: Encodable { let image_url: String }
        let model: String
        let prompt: String
        let size: String
        let quality: String
        let images: [Reference]?
        let store: Bool?
        let n = 1
        let output_format = "jpeg"
    }

    private struct Result: Decodable {
        struct Image: Decodable { let b64_json: String? }
        let data: [Image]
    }
}
