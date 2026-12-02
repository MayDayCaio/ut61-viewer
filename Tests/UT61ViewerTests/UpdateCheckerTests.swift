import Foundation
import Testing
@testable import UT61Viewer

@Test func comparesSemanticVersions() {
    #expect(UpdateChecker.isNewer("v1.0.1", than: "1.0.0"))
    #expect(UpdateChecker.isNewer("1.10.0", than: "1.9.9"))
    #expect(UpdateChecker.isNewer("v2", than: "1.9"))
    #expect(!UpdateChecker.isNewer("v1.0.0", than: "1.0.0"))
    #expect(!UpdateChecker.isNewer("1.0", than: "1.0.0"))
    #expect(!UpdateChecker.isNewer("0.9.0", than: "1.0.0"))
}

@Test func ignoresUnparseableVersions() {
    #expect(!UpdateChecker.isNewer("nightly", than: "1.0.0"))
}

@Test func parsesLatestReleaseResponse() throws {
    let json = Data(#"{"tag_name":"v1.2.0","html_url":"https://github.com/MayDayCaio/ut61-viewer/releases/tag/v1.2.0","draft":false}"#.utf8)
    let release = try UpdateChecker.parseRelease(json)
    #expect(release.version == "v1.2.0")
    #expect(release.url.absoluteString == "https://github.com/MayDayCaio/ut61-viewer/releases/tag/v1.2.0")
}
