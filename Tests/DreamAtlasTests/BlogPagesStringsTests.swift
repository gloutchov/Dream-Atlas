@testable import DreamAtlas
import Testing

@Test func usesAShortPublishLabelAndExplainsPublicVisibilitySeparately() {
    #expect(BlogPagesString.confirm.text(in: .italian) == "Pubblica")
    #expect(BlogPagesString.confirm.text(in: .english) == "Publish")
    #expect(BlogPagesString.exposure.text(in: .italian).contains("Questa edizione sarà pubblica."))
    #expect(BlogPagesString.exposure.text(in: .english).contains("This edition will be public."))
}

@Test func reportsEditionSizeAndUploadedMegabytesInTheInterfaceLanguage() {
    let summary = BlogPagesString.summary(30, 85, 123_450_000)
    #expect(summary.text(in: .italian).contains("123,45 MB"))
    #expect(summary.text(in: .english).contains("123.45 MB"))
    #expect(BlogPagesString.uploading(6, 85, 12_500_000).text(in: .italian).contains("12,50 MB"))
    #expect(BlogPagesString.uploaded(8).text(in: .english).contains("<0.01 MB"))
    #expect(BlogPagesString.uploaded(0).text(in: .english).contains("0.00 MB"))
}
