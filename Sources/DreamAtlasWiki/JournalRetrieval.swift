import Foundation

package enum JournalRetrieval {
    private static let locale = Locale(identifier: "en_US_POSIX")
    private static let common: Set<String> = [
        "about", "across", "among", "between", "dream", "dreams", "from", "have", "interpretations", "journal",
        "recurring", "show", "some", "tell", "that", "them", "their", "these", "this", "those", "what", "when",
        "which", "with", "would", "your",
        "alcuni", "anche", "cosa", "come", "dagli", "dalla", "delle", "dello", "diario", "dimmi", "dove",
        "interpretazioni", "nei", "nella", "parla", "perche", "quali", "questa", "questo", "ricorrenti", "ricorrono", "ripetono", "dei", "degli", "sogni", "sogno", "sono", "temi",
    ]

    package static func terms(_ value: String) -> [String] {
        let tokens = folded(value).split { !$0.isLetter && !$0.isNumber && $0 != "_" }
        var seen: Set<String> = []
        var result: [String] = []
        for token in tokens {
            let word = String(token)
            guard word.count >= 2, !common.contains(word), seen.insert(word).inserted else { continue }
            result.append(word)
            if result.count == 32 { break }
        }
        return result
    }

    package static func matches(_ terms: [String], in sources: [JournalSource], limit: Int,
                                requireMatch: Bool = false) throws -> [JournalSource] {
        var ranked: [(Int, Int, JournalSource)] = []
        for (index, source) in sources.enumerated() {
            if index.isMultiple(of: 32) { try Task.checkCancellation() }
            let title = folded(source.title)
            let tags = Set(source.tags.map(folded))
            var score = 0
            if !terms.isEmpty {
                let body = folded(source.text)
                for term in terms {
                    if tags.contains(term) { score += 12 }
                    if title.contains(term) { score += 5 }
                    if body.contains(term) { score += 2 }
                }
            }
            if score > 0 || !requireMatch { ranked.append((score, index, source)) }
        }
        let sorted = ranked.sorted {
            $0.0 == $1.0 ? $0.1 < $1.1 : $0.0 > $1.0
        }
        return sorted.prefix(limit).map { $0.2 }
    }

    package static func wikiMatches(_ terms: [String], in notes: [WikiNote], limit: Int, requireMatch: Bool) -> [WikiNote] {
        var ranked: [(score: Int, index: Int, note: WikiNote)] = []
        for (index, note) in notes.enumerated() {
            let text = folded(note.title + " " + note.indexText)
            let score = terms.filter { term in text.contains(term) }.count
            if score > 0 || !requireMatch { ranked.append((score, index, note)) }
        }
        let sorted = ranked.sorted {
            $0.score == $1.score ? $0.index < $1.index : $0.score > $1.score
        }
        return sorted.prefix(limit).map(\.note)
    }

    package static func excerpt(_ text: String, matching terms: [String], maxBytes: Int) -> String {
        guard text.utf8.count > maxBytes else { return text }
        let match = terms.lazy.compactMap { term in
            text.range(of: term, options: [.caseInsensitive, .diacriticInsensitive], locale: locale)
        }.first
        if let match, match.lowerBound != text.startIndex {
            let start = text.index(match.lowerBound, offsetBy: -(maxBytes / 8), limitedBy: text.startIndex) ?? text.startIndex
            if start != text.startIndex { return "… " + clipped(String(text[start...]), maxBytes: max(0, maxBytes - 4)) }
        }
        return clipped(text, maxBytes: maxBytes)
    }

    package static func clipped(_ text: String, maxBytes: Int) -> String {
        guard maxBytes > 0 else { return "" }
        guard text.utf8.count > maxBytes else { return text }
        let budget = max(0, maxBytes - 3)
        var size = 0
        var result = String.UnicodeScalarView()
        for scalar in text.unicodeScalars {
            let bytes = scalar.utf8.count
            if size + bytes > budget { break }
            result.append(scalar)
            size += bytes
        }
        return maxBytes >= 3 ? String(result) + "…" : String(result)
    }

    private static func folded(_ value: String) -> String {
        value.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: locale)
    }
}
