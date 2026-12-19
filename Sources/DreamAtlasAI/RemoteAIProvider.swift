import Foundation

package enum RemoteAIProvider: String, CaseIterable, Sendable {
    case openAI, grok, gemini, claude

    package var name: String {
        switch self {
        case .openAI: "OpenAI"
        case .grok: "Grok"
        case .gemini: "Gemini"
        case .claude: "Claude"
        }
    }

    package var host: String {
        switch self {
        case .openAI: "api.openai.com"
        case .grok: "api.grok.com"
        case .gemini: "generativelanguage.googleapis.com"
        case .claude: "api.anthropic.com"
        }
    }

    package func acceptsModelID(_ value: String) -> Bool {
        Self.acceptsIdentifier(value) && (self != .gemini || !value.contains(":"))
    }

    package static func acceptsIdentifier(_ value: String) -> Bool {
        guard (1...256).contains(value.utf8.count), let first = value.utf8.first, isAlphanumeric(first) else { return false }
        return value.utf8.allSatisfy { isAlphanumeric($0) || [45, 46, 58, 95].contains($0) }
    }

    private static func isAlphanumeric(_ byte: UInt8) -> Bool {
        (48...57).contains(byte) || (65...90).contains(byte) || (97...122).contains(byte)
    }
}
