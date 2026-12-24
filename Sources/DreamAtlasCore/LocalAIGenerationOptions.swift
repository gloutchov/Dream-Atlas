package struct LocalAIGenerationOptions: Codable, Equatable, Sendable {
    package static let temperatureRange = 0.0...1.0
    package static let contextRange = 512...131_072
    package static let outputRange = 64...8_192
    package static let timeoutRange = 10...300

    package let temperature: Double
    package let contextTokens: Int?
    package let outputTokens: Int
    package let timeoutSeconds: Int

    package init(temperature: Double, contextTokens: Int?, outputTokens: Int, timeoutSeconds: Int) {
        self.temperature = temperature
        self.contextTokens = contextTokens
        self.outputTokens = outputTokens
        self.timeoutSeconds = timeoutSeconds
    }

    package var isValid: Bool {
        Self.temperatureRange.contains(temperature)
            && contextTokens.map(Self.contextRange.contains) != false
            && Self.outputRange.contains(outputTokens)
            && Self.timeoutRange.contains(timeoutSeconds)
    }

    package func forProvider(_ provider: LocalAIProvider) -> Self {
        guard !provider.supportsRequestContext, contextTokens != nil else { return self }
        return Self(temperature: temperature, contextTokens: nil, outputTokens: outputTokens, timeoutSeconds: timeoutSeconds)
    }
}
