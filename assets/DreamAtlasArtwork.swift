import Foundation

package enum DreamAtlasArtwork {
    package static let logo: Data? = {
        let url = Bundle.main.url(forResource: "Dream Atlas", withExtension: "png")
            ?? Bundle.module.url(forResource: "Dream Atlas", withExtension: "png")
        return url.flatMap { try? Data(contentsOf: $0) }
    }()
}
