import Foundation

package struct OllamaLimits: Decodable, Equatable, Sendable {
    package let port: Int
    package let probeSeconds: Int
    package let generationSeconds: Int
    package let storyBytes: Int
    package let fragmentCount: Int
    package let responseBytes: Int
    package let outputTokens: Int

    package static let defaults = Self(port: 11434, probeSeconds: 5, generationSeconds: 120, storyBytes: 6_000,
                                       fragmentCount: 60, responseBytes: 262_144, outputTokens: 2_048)

    package static func validPort(_ port: Int) -> Bool { (1...65_535).contains(port) }

    private init(port: Int, probeSeconds: Int, generationSeconds: Int, storyBytes: Int,
                 fragmentCount: Int, responseBytes: Int, outputTokens: Int) {
        self.port = port
        self.probeSeconds = probeSeconds
        self.generationSeconds = generationSeconds
        self.storyBytes = storyBytes
        self.fragmentCount = fragmentCount
        self.responseBytes = responseBytes
        self.outputTokens = outputTokens
    }

    package init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = Self.defaults
        let port = try c.decodeIfPresent(Int.self, forKey: .port) ?? defaults.port
        let probe = try c.decodeIfPresent(Int.self, forKey: .probeSeconds) ?? defaults.probeSeconds
        let generation = try c.decodeIfPresent(Int.self, forKey: .generationSeconds) ?? defaults.generationSeconds
        let story = try c.decodeIfPresent(Int.self, forKey: .storyBytes) ?? defaults.storyBytes
        let count = try c.decodeIfPresent(Int.self, forKey: .fragmentCount) ?? defaults.fragmentCount
        let response = try c.decodeIfPresent(Int.self, forKey: .responseBytes) ?? defaults.responseBytes
        let tokens = try c.decodeIfPresent(Int.self, forKey: .outputTokens) ?? defaults.outputTokens
        guard Self.validPort(port), (1...30).contains(probe), (10...300).contains(generation),
              (128...24_000).contains(story), (1...200).contains(count),
              (16_384...1_048_576).contains(response), (64...8_192).contains(tokens) else {
            throw DecodingError.dataCorrupted(.init(codingPath: c.codingPath, debugDescription: "Invalid Ollama limits"))
        }
        self.init(port: port, probeSeconds: probe, generationSeconds: generation, storyBytes: story,
                  fragmentCount: count, responseBytes: response, outputTokens: tokens)
    }

    private enum CodingKeys: String, CodingKey {
        case port, probeSeconds, generationSeconds, storyBytes, fragmentCount, responseBytes, outputTokens
    }
}
