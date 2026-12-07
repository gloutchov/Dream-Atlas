import Foundation

public struct PagesRepository: Equatable, Sendable {
    public let owner: String
    public let repository: String

    public var name: String { "\(owner)/\(repository)" }

    public init?(owner: String, repository: String) {
        let lowerName = repository.lowercased()
        guard Self.validName(owner, limit: 39, separators: "-"),
              Self.validName(repository, limit: 100, separators: "-_."),
              !lowerName.hasSuffix(".git"), lowerName != "dream-atlas",
              lowerName != "\(owner.lowercased()).github.io" else { return nil }
        self.owner = owner
        self.repository = repository
    }

    private static func validName(_ value: String, limit: Int, separators: String) -> Bool {
        guard (1...limit).contains(value.utf8.count),
              let first = value.first, first.isLetter || first.isNumber,
              let last = value.last, last.isLetter || last.isNumber else { return false }
        return value.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || separators.contains($0)) }
    }
}

public struct PagesDestination: Codable, Equatable, Sendable {
    public let owner: String
    public let repository: String
    public let repositoryID: Int64

    public var name: String { "\(owner)/\(repository)" }

    public init?(repository: PagesRepository, repositoryID: Int64) {
        guard repositoryID > 0 else { return nil }
        owner = repository.owner
        self.repository = repository.repository
        self.repositoryID = repositoryID
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let owner = try values.decode(String.self, forKey: .owner)
        let repository = try values.decode(String.self, forKey: .repository)
        let id = try values.decode(Int64.self, forKey: .repositoryID)
        guard let repository = PagesRepository(owner: owner, repository: repository),
              let destination = Self(repository: repository, repositoryID: id) else {
            throw DecodingError.dataCorrupted(.init(codingPath: values.codingPath,
                                                   debugDescription: "Invalid Pages destination"))
        }
        self = destination
    }
}
