import Foundation

public struct BlogLimits: Decodable, Equatable, Sendable {
    public let desktopImageEdge: Int
    public let mobileImageEdge: Int
    public let webpQuality: Int
    public let jpegQuality: Double
    public let diskReserveBytes: Int

    public static let defaults = Self(desktopImageEdge: 1600, mobileImageEdge: 720,
                                      webpQuality: 82, jpegQuality: 0.9, diskReserveBytes: 64 * 1024 * 1024)

    private init(desktopImageEdge: Int, mobileImageEdge: Int, webpQuality: Int, jpegQuality: Double, diskReserveBytes: Int) {
        self.desktopImageEdge = desktopImageEdge
        self.mobileImageEdge = mobileImageEdge
        self.webpQuality = webpQuality
        self.jpegQuality = jpegQuality
        self.diskReserveBytes = diskReserveBytes
    }

    private enum CodingKeys: String, CodingKey { case desktopImageEdge, mobileImageEdge, webpQuality, jpegQuality, diskReserveBytes }

    public init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        let desktop = try fields.decodeIfPresent(Int.self, forKey: .desktopImageEdge) ?? Self.defaults.desktopImageEdge
        let mobile = try fields.decodeIfPresent(Int.self, forKey: .mobileImageEdge) ?? Self.defaults.mobileImageEdge
        let quality = try fields.decodeIfPresent(Int.self, forKey: .webpQuality) ?? Self.defaults.webpQuality
        let jpeg = try fields.decodeIfPresent(Double.self, forKey: .jpegQuality) ?? Self.defaults.jpegQuality
        let reserve = try fields.decodeIfPresent(Int.self, forKey: .diskReserveBytes) ?? Self.defaults.diskReserveBytes
        guard (320...2048).contains(desktop), (240...desktop).contains(mobile),
              (1...100).contains(quality), (0.1...1).contains(jpeg), (0...(1024 * 1024 * 1024)).contains(reserve) else {
            throw DecodingError.dataCorrupted(.init(codingPath: fields.codingPath, debugDescription: "Invalid blog limits"))
        }
        self.init(desktopImageEdge: desktop, mobileImageEdge: mobile, webpQuality: quality, jpegQuality: jpeg,
                  diskReserveBytes: reserve)
    }
}
