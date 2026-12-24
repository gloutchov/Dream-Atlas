import Foundation

package struct LocalAILimits: Decodable, Equatable, Sendable {
    private let ollamaPort: Int
    private let lmStudioPort: Int
    private let unslothPort: Int
    private let colibriPort: Int
    private let strataPort: Int
    package let probeSeconds: Int
    package var generationSeconds: Int { generation.timeoutSeconds }
    package let storyBytes: Int
    package let fragmentCount: Int
    package let responseBytes: Int
    package var outputTokens: Int { generation.outputTokens }
    package let generation: LocalAIGenerationOptions

    package static let storyByteRange = 128...24_000

    package static let defaults = Self(ollamaPort: 11434, lmStudioPort: 1234, unslothPort: 8888, colibriPort: 8000, strataPort: 8791,
                                       probeSeconds: 5, storyBytes: 6_000, fragmentCount: 60, responseBytes: 262_144,
                                       generation: .init(temperature: 0, contextTokens: nil, outputTokens: 2_048, timeoutSeconds: 120))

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
                 probeSeconds: Int, storyBytes: Int, fragmentCount: Int, responseBytes: Int,
                 generation: LocalAIGenerationOptions) {
        self.ollamaPort = ollamaPort
        self.lmStudioPort = lmStudioPort
        self.unslothPort = unslothPort
        self.colibriPort = colibriPort
        self.strataPort = strataPort
        self.probeSeconds = probeSeconds
        self.storyBytes = storyBytes
        self.fragmentCount = fragmentCount
        self.responseBytes = responseBytes
        self.generation = generation
    }

    package func applying(storyBytes: Int, generation: LocalAIGenerationOptions? = nil) -> Self {
        let options = generation.flatMap { $0.isValid ? $0 : nil } ?? self.generation
        return Self(ollamaPort: ollamaPort, lmStudioPort: lmStudioPort, unslothPort: unslothPort,
                    colibriPort: colibriPort, strataPort: strataPort, probeSeconds: probeSeconds,
                    storyBytes: Self.storyByteRange.contains(storyBytes) ? storyBytes : self.storyBytes,
                    fragmentCount: fragmentCount, responseBytes: responseBytes, generation: options)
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
        let timeout = try c.decodeIfPresent(Int.self, forKey: .generationSeconds) ?? defaults.generationSeconds
        let story = try c.decodeIfPresent(Int.self, forKey: .storyBytes) ?? defaults.storyBytes
        let count = try c.decodeIfPresent(Int.self, forKey: .fragmentCount) ?? defaults.fragmentCount
        let response = try c.decodeIfPresent(Int.self, forKey: .responseBytes) ?? defaults.responseBytes
        let tokens = try c.decodeIfPresent(Int.self, forKey: .outputTokens) ?? defaults.outputTokens
        let temperature = try c.decodeIfPresent(Double.self, forKey: .temperature) ?? defaults.generation.temperature
        let context = try c.decodeIfPresent(Int.self, forKey: .contextTokens)
        let generation = LocalAIGenerationOptions(temperature: temperature, contextTokens: context,
                                                 outputTokens: tokens, timeoutSeconds: timeout)
        guard [ollama, studio, unsloth, colibri, strata].allSatisfy(Self.validPort),
              (1...30).contains(probe), generation.isValid, Self.storyByteRange.contains(story),
              (1...200).contains(count), (16_384...1_048_576).contains(response) else {
            throw DecodingError.dataCorrupted(.init(codingPath: c.codingPath, debugDescription: "Invalid local AI limits"))
        }
        self.init(ollamaPort: ollama, lmStudioPort: studio, unslothPort: unsloth, colibriPort: colibri, strataPort: strata,
                  probeSeconds: probe, storyBytes: story, fragmentCount: count, responseBytes: response,
                  generation: generation)
    }

    private enum CodingKeys: String, CodingKey {
        case port, ollamaPort, lmStudioPort, unslothPort, colibriPort, strataPort
        case probeSeconds, generationSeconds, storyBytes, fragmentCount, responseBytes, outputTokens, temperature, contextTokens
    }
}
