package enum LocalAIProvider: String, CaseIterable, Sendable {
    case ollama, lmStudio, unsloth, colibri, strata

    package var name: String {
        switch self {
        case .ollama: "Ollama"
        case .lmStudio: "LM Studio"
        case .unsloth: "Unsloth Studio"
        case .colibri: "Colibrì"
        case .strata: "Strata"
        }
    }

    package var supportsCredentials: Bool { self != .ollama }
    package var supportsRequestContext: Bool { self == .ollama }

    package func acceptsModelID(_ id: String) -> Bool {
        let lower = id.lowercased()
        let symbols = self == .ollama ? "-_.:/" : "-_.:/@+"
        return (1...180).contains(id.utf8.count)
            && id.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || symbols.contains($0)) }
            && !lower.contains("://") && !lower.contains("..")
            && !lower.contains("-cloud") && !lower.contains(":cloud") && !lower.hasPrefix("/")
    }
}
