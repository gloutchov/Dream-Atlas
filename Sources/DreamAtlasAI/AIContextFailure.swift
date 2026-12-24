import Foundation

enum AIContextFailure {
    static func matches(_ data: Data) -> Bool {
        guard let envelope = try? JSONDecoder().decode(Envelope.self, from: data) else { return false }
        let codes = ["context_length_exceeded", "context_window_exceeded", "prompt_too_long", "input_too_long"]
        let code = envelope.errorObject?.code ?? envelope.code
        if let code, codes.contains(code.lowercased()) { return true }

        let message = (envelope.errorObject?.message ?? envelope.errorText ?? envelope.message ?? envelope.detail ?? "")
            .lowercased()
        let contextTerms = ["context length", "context window", "context size", "context overflows"]
        let rejectionTerms = ["exceed", "too long", "maximum", "only", "overflow"]
        return contextTerms.contains(where: message.contains) && rejectionTerms.contains(where: message.contains)
    }

    private struct Envelope: Decodable {
        struct ErrorObject: Decodable {
            let code: String?
            let message: String?

            enum CodingKeys: String, CodingKey { case code, message }

            init(from decoder: any Decoder) throws {
                let fields = try decoder.container(keyedBy: CodingKeys.self)
                code = try? fields.decode(String.self, forKey: .code)
                message = try? fields.decode(String.self, forKey: .message)
            }
        }

        let errorObject: ErrorObject?
        let errorText: String?
        let code: String?
        let message: String?
        let detail: String?

        enum CodingKeys: String, CodingKey { case error, code, message, detail }

        init(from decoder: any Decoder) throws {
            let fields = try decoder.container(keyedBy: CodingKeys.self)
            errorObject = try? fields.decode(ErrorObject.self, forKey: .error)
            errorText = try? fields.decode(String.self, forKey: .error)
            code = try? fields.decode(String.self, forKey: .code)
            message = try? fields.decode(String.self, forKey: .message)
            detail = try? fields.decode(String.self, forKey: .detail)
        }
    }

    static func canReportContext(_ status: Int) -> Bool {
        status == 400 || status == 413 || status == 422 || status == 500
    }
}
