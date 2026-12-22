import XCTest
@testable import LumaView

final class UpdateCheckerTests: XCTestCase {
    @MainActor
    func testFoundVersionStaysInTheMenuAfterTheBannerIsDismissed() {
        let checker = UpdateChecker()
        XCTAssertFalse(checker.showsUpdateBanner)
        checker.announce("2.0.0")
        XCTAssertTrue(checker.showsUpdateBanner)
        checker.dismissBanner()
        XCTAssertFalse(checker.showsUpdateBanner)
        XCTAssertEqual(checker.availableVersion, "2.0.0")
        checker.announce("2.1.0")
        XCTAssertTrue(checker.showsUpdateBanner, "Dismissing one version must not hide the next one")
        checker.announce(nil)
        XCTAssertFalse(checker.hasUpdate)
    }

    func testAppTakesOnlySignedUpdatesFromItsOwnSite() throws {
        let info = try XCTUnwrap(Bundle.main.infoDictionary)
        XCTAssertEqual(info["SUFeedURL"] as? String, "https://glimview.web.app/appcast.xml")
        XCTAssertEqual((info["SUPublicEDKey"] as? String)?.count, 44)
        for key in ["SUEnableAutomaticChecks", "SUVerifyUpdateBeforeExtraction", "SURequireSignedFeed", "SURequireFeedBundleIdentifier"] {
            XCTAssertEqual(info[key] as? Bool, true, key)
        }
    }

    func testSparkleLicenseIsBundled() throws {
        XCTAssertTrue(try XCTUnwrap(LumaAboutLicense.sparkle.licenseText()).contains("Andy Matuschak"))
    }
}
