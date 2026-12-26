import XCTest
import UIKit
@testable import Kojaya

final class KeychainJourneyTests: XCTestCase {
    #if KOJAYA_BRANDED
    @MainActor
    func testEveryBrandedImageIsBundled() {
        for asset in KojayaArtworkAsset.allCases {
            XCTAssertNotNil(UIImage(named: asset.rawValue), asset.rawValue)
        }
    }
    #endif

    @MainActor
    func testRestoreAndLogoutAcrossKeychainInstances() async throws {
        // Unique namespace keeps QA and unrelated simulator sessions untouched.
        let service = "test.kojaya.\(UUID().uuidString)"
        let original = KeychainTokenStore(service: service)
        defer { try? original.deleteToken() }
        try original.saveToken("initial-fixture")
        try original.saveToken("rotated-fixture")
        let reopened = KeychainTokenStore(service: service)
        XCTAssertEqual(try reopened.readToken(), "rotated-fixture")

        let controller = MemberSessionController(
            tokenStore: reopened,
            sessionService: SimulatedSessionService(),
            memberDataService: SimulatedMemberDataService()
        )
        await controller.restoreSession()
        guard case .active = controller.status else { return XCTFail("Restore failed") }
        let result = await controller.logout()
        XCTAssertNil(result.notice)
        XCTAssertNil(try original.readToken())
        await controller.restoreSession()
        XCTAssertEqual(controller.status, .signedOut)
    }
}
