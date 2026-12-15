import Foundation

package struct LocalAILimits: Decodable, Equatable, Sendable {
    private let ollamaPort: Int
    private let lmStudioPort: Int
    private let unslothPort: Int
    private let colibriPort: Int
    private let strataPort: Int
    package let probeSeconds: Int
    package let generationSeconds: Int
    package let storyBytes: Int
    package let fragmentCount: Int
    package let responseBytes: Int
    package let outputTokens: Int

    package static let defaults = Self(ollamaPort: 11434, lmStudioPort: 1234, unslothPort: 8888, colibriPort: 8000, strataPort: 8791,
                                       probeSeconds: 5, generationSeconds: 120, storyBytes: 6_000,
                                       fragmentCount: 60, responseBytes: 262_144, outputTokens: 2_048)

    package static func validPort(_ port: Int) -> Bool { (1...65_535).contains(port) }

    package func port(for provider: LocalAIProvider) -> Int {
        switch provider {
        case .ollama: ollamaPort
        case .lmStudio: lmStudioPort
        case .unsloth: unslothPort
        case .colibri: colibriPort
        case .strata: strataPort
        }
    }

    private init(ollamaPort: Int, lmStudioPort: Int, unslothPort: Int, colibriPort: Int, strataPort: Int,
                 probeSeconds: Int, generationSeconds: Int, storyBytes: Int,
                 fragmentCount: Int, responseBytes: Int, outputTokens: Int) {
        self.ollamaPort = ollamaPort
        self.lmStudioPort = lmStudioPort
        self.unslothPort = unslothPort
        self.colibriPort = colibriPort
        self.strataPort = strataPort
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
        let ollama = try c.decodeIfPresent(Int.self, forKey: .ollamaPort)
            ?? c.decodeIfPresent(Int.self, forKey: .port) ?? defaults.ollamaPort
        let studio = try c.decodeIfPresent(Int.self, forKey: .lmStudioPort) ?? defaults.lmStudioPort
        let unsloth = try c.decodeIfPresent(Int.self, forKey: .unslothPort) ?? defaults.unslothPort
        let colibri = try c.decodeIfPresent(Int.self, forKey: .colibriPort) ?? defaults.colibriPort
        let strata = try c.decodeIfPresent(Int.self, forKey: .strataPort) ?? defaults.strataPort
        let probe = try c.decodeIfPresent(Int.self, forKey: .probeSeconds) ?? defaults.probeSeconds
        let generation = try c.decodeIfPresent(Int.self, forKey: .generationSeconds) ?? defaults.generationSeconds
        let story = try c.decodeIfPresent(Int.self, forKey: .storyBytes) ?? defaults.storyBytes
        let count = try c.decodeIfPresent(Int.self, forKey: .fragmentCount) ?? defaults.fragmentCount
        let response = try c.decodeIfPresent(Int.self, forKey: .responseBytes) ?? defaults.responseBytes
        let tokens = try c.decodeIfPresent(Int.self, forKey: .outputTokens) ?? defaults.outputTokens
        guard [ollama, studio, unsloth, colibri, strata].allSatisfy(Self.validPort),
              (1...30).contains(probe), (10...300).contains(generation), (128...24_000).contains(story),
              (1...200).contains(count), (16_384...1_048_576).contains(response), (64...8_192).contains(tokens) else {
            throw DecodingError.dataCorrupted(.init(codingPath: c.codingPath, debugDescription: "Invalid local AI limits"))
        }
        self.init(ollamaPort: ollama, lmStudioPort: studio, unslothPort: unsloth, colibriPort: colibri, strataPort: strata,
                  probeSeconds: probe, generationSeconds: generation, storyBytes: story,
                  fragmentCount: count, responseBytes: response, outputTokens: tokens)
    }

    private enum CodingKeys: String, CodingKey {
        case port, ollamaPort, lmStudioPort, unslothPort, colibriPort, strataPort
        case probeSeconds, generationSeconds, storyBytes, fragmentCount, responseBytes, outputTokens
    }
}
