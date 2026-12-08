import Foundation
import Testing
@testable import TutoFrameCore

@Test func versionsCompareNumericallyAndRejectMalformedInput() throws {
    let old = try AppVersion("v0.2.9")
    let new = try AppVersion("0.2.10")
    #expect(new > old)
    #expect(try AppVersion("1.0.0") > new)
    for text in ["1.2", "1.02.3", "1.2.3-beta", "1.2.3<script>", "-1.2.3", "9999999999999999999999.2.3"] {
        #expect(throws: (any Error).self) { try AppVersion(text) }
    }
}
@Test func updateFeedRejectsForeignInstallerAndDraftRelease() throws {
    let trusted = ReleaseCandidate(tag: "v0.2.10", page: "https://github.com/khanhpn/tuto_frame/releases/tag/v0.2.10", draft: false,
        assets: [.init(name: "TutoFrame-arm64.dmg", url: "https://github.com/khanhpn/tuto_frame/releases/download/v0.2.10/TutoFrame-arm64.dmg")])
    #expect(try trusted.validated(current: AppVersion("0.2.9")) != nil)
    #expect(try trusted.validated(current: AppVersion("0.2.10")) == nil)
    var foreign = trusted
    foreign.page = "https://github.com/another/project/releases/tag/v0.2.10"
    #expect(throws: (any Error).self) { try foreign.validated(current: AppVersion("0.2.9")) }
    foreign = trusted; foreign.draft = true
    #expect(try foreign.validated(current: AppVersion("0.2.9")) == nil)
    foreign = trusted; foreign.assets[0].url = "https://github.com.evil.test/file.dmg"
    #expect(throws: (any Error).self) { try foreign.validated(current: AppVersion("0.2.9")) }
}
