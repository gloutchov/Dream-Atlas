import Foundation

enum AIJSON {
    static func payload(_ text: String) -> Data {
        let response = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let lines = response.split(whereSeparator: \.isNewline)
        if let first = lines.first, ["```json", "```"].contains(first.lowercased()), lines.last == "```" {
            return Data(lines.dropFirst().dropLast().joined(separator: "\n").utf8)
        }
        return Data(response.utf8)
    }
}
