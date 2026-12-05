import Foundation

public struct PagesDestination: Decodable, Equatable, Sendable {
    public let owner: String
    public let repository: String
    public let repositoryID: Int64
    public let requestTimeoutSeconds: Int

    public var name: String { "\(owner)/\(repository)" }

    private enum CodingKeys: String, CodingKey {
        case owner, repository, repositoryID, requestTimeoutSeconds
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let owner = try values.decode(String.self, forKey: .owner)
        let repository = try values.decode(String.self, forKey: .repository)
        let id = try values.decode(Int64.self, forKey: .repositoryID)
        let timeout = try values.decodeIfPresent(Int.self, forKey: .requestTimeoutSeconds) ?? 20
        guard Self.validName(owner, limit: 39, separators: "-"),
              Self.validName(repository, limit: 100, separators: "-_."),
              !repository.lowercased().hasSuffix(".git"), repository.lowercased() != "dream-atlas",
              repository.lowercased() != "\(owner.lowercased()).github.io",
              id > 0, (5...60).contains(timeout) else {
            throw DecodingError.dataCorrupted(.init(codingPath: values.codingPath,
                                                   debugDescription: "Invalid Pages destination"))
        }
        self.owner = owner
        self.repository = repository
        repositoryID = id
        requestTimeoutSeconds = timeout
    }

    private static func validName(_ value: String, limit: Int, separators: String) -> Bool {
        guard (1...limit).contains(value.utf8.count),
              let first = value.first, first.isLetter || first.isNumber,
              let last = value.last, last.isLetter || last.isNumber else { return false }
        return value.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || separators.contains($0)) }
    }
}
