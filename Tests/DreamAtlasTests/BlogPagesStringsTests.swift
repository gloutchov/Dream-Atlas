@testable import DreamAtlas
import Testing

@Test func reportsEditionSizeAndUploadedMegabytesInTheInterfaceLanguage() {
    let summary = BlogPagesString.summary(30, 85, 123_450_000)
    #expect(summary.text(in: .italian).contains("123,45 MB"))
    #expect(summary.text(in: .english).contains("123.45 MB"))
    #expect(BlogPagesString.uploading(6, 85, 12_500_000).text(in: .italian).contains("12,50 MB"))
    #expect(BlogPagesString.uploaded(8).text(in: .english).contains("<0.01 MB"))
    #expect(BlogPagesString.uploaded(0).text(in: .english).contains("0.00 MB"))
}
