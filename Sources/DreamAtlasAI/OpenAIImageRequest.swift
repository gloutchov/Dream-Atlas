import DreamAtlasCore
import Foundation

package enum OpenAIImageInputError: Error, Equatable {
    case emptyPrompt, promptLimit, commentLimit, referenceCount, referenceBytes
}

package struct OpenAIImageReference: Identifiable, Equatable, Sendable {
    package let id = UUID()
    package let data: Data
    package var comment = ""

    package init(image: DreamImage) { data = image.data }

    package static func load(from url: URL, limits: ImageLimits) throws -> Self {
        let image = try DreamImageImporter.load(from: url, limits: limits)
        return Self(image: image)
    }

    var dataURL: String {
        // The importer re-encodes a validated JPEG or PNG; JPEG starts with SOI.
        let mime = data.starts(with: [0xFF, 0xD8]) ? "image/jpeg" : "image/png"
        return "data:\(mime);base64,\(data.base64EncodedString())"
    }
}

package struct OpenAIImageRequest: Equatable, Sendable {
    package let model: String
    package let prompt: String
    package let references: [OpenAIImageReference]

    package init(model: String, prompt: String, references: [OpenAIImageReference],
                 limits: OpenAIImageLimits, language: InterfaceLanguage) throws {
        guard OpenAIImageClient.supports(model) else { throw RemoteAIError.model }
        let prompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty else { throw OpenAIImageInputError.emptyPrompt }
        guard prompt.utf8.count <= limits.promptBytes else { throw OpenAIImageInputError.promptLimit }
        guard references.count <= limits.referenceCount else { throw OpenAIImageInputError.referenceCount }
        guard references.reduce(0, { $0 + $1.data.count }) <= limits.referenceBytes else {
            throw OpenAIImageInputError.referenceBytes
        }
        guard references.allSatisfy({ $0.comment.utf8.count <= limits.commentBytes }) else {
            throw OpenAIImageInputError.commentLimit
        }
        let labelledComments = references.enumerated().compactMap { index, reference -> String? in
            let comment = reference.comment.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !comment.isEmpty else { return nil }
            return "\(index + 1). \(comment)"
        }
        let label = language == .italian ? "Foto di riferimento in ordine di allegato" : "Reference photos in attachment order"
        let fullPrompt = labelledComments.isEmpty ? prompt :
            ([prompt, "", label] + labelledComments).joined(separator: "\n")
        guard fullPrompt.utf8.count <= limits.promptBytes else { throw OpenAIImageInputError.promptLimit }
        self.model = model
        self.prompt = fullPrompt
        self.references = references
    }
}
