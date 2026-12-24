indirect enum AIResponseSchema: Encodable, Sendable {
    case string
    case array(AIResponseSchema)
    case object([String: AIResponseSchema])

    static let corrections = Self.object(["fragments": .array(.string)])
    static let wiki = Self.object([
        "tags": .array(.string),
        "topics": .array(.object(["name": .string, "summary": .string])),
        "aliases": .array(.object(["tag": .string, "synonym": .string])),
        "links": .array(.object(["from": .string, "to": .string, "reason": .string])),
    ])

    private enum CodingKeys: String, CodingKey { case type, items, properties, required, additionalProperties }

    func encode(to encoder: any Encoder) throws {
        var fields = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .string:
            try fields.encode("string", forKey: .type)
        case let .array(items):
            try fields.encode("array", forKey: .type)
            try fields.encode(items, forKey: .items)
        case let .object(properties):
            try fields.encode("object", forKey: .type)
            try fields.encode(properties, forKey: .properties)
            try fields.encode(properties.keys.sorted(), forKey: .required)
            try fields.encode(false, forKey: .additionalProperties)
        }
    }
}
