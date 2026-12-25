import XCTest
@testable import KojayaCore

final class MemberHomePolicyTests: XCTestCase {
    func testAllNineHomeAssetsAreMappedAndWalletDiffersFromStoreCredit() {
        let actionAssets = Set(HomeQuickAction.allActions.map(\.asset))
        XCTAssertEqual(actionAssets.count, 8)
        XCTAssertFalse(actionAssets.contains(.homeWallet))
        XCTAssertTrue(actionAssets.contains(.homeStoreCredit))
        XCTAssertNotEqual(KojayaArtworkAsset.homeWallet.rawValue, KojayaArtworkAsset.homeStoreCredit.rawValue)

        let storeCreditAction = HomeQuickAction.allActions.first { $0.id == .storeCredit }
        XCTAssertEqual(storeCreditAction?.asset, .homeStoreCredit)
        XCTAssertEqual(storeCreditAction?.title, "Saldo Toko")
    }

    func testEmptyAbilitiesRestrictsDashboardAccess() {
        let snapshot = SessionSnapshot(
            user: SessionUser(id: 1, name: "Anggota Tanpa Izin", email: "empty@example.org"),
            abilities: []
        )

        let routing = MemberHomePolicy.resolve(snapshot: snapshot)
        guard case .restricted = routing else {
            return XCTFail("Expected restricted state for empty abilities, got \(routing)")
        }
    }

    func testOnboardingStatusesRouteToOnboardingView() {
        let cases: [(String, String)] = [
            ("under_review", "waiting_final_approval"),
            ("revision_required", "revision_required"),
            ("rejected", "rejected"),
            ("waiting_verification", "waiting_admin_acceptance")
        ]

        for (experience, expectedStep) in cases {
            let snapshot = SessionSnapshot(
                user: SessionUser(id: 2, name: "Calon Anggota", email: "onboard@example.org"),
                abilities: ["member:read"],
                lifecycleExperience: experience
            )
            let routing = MemberHomePolicy.resolve(snapshot: snapshot)
            XCTAssertEqual(routing, .onboarding(step: expectedStep))
        }
    }

    func testBlockedMissingAndUnknownLifecycleRestrictAccess() {
        for experience in ["BLOCKED_UNKNOWN", "unexpected_future_status", nil] as [String?] {
            let snapshot = SessionSnapshot(
                user: SessionUser(id: 3, name: "Anggota", email: "member@example.org"),
                abilities: ["member:read"],
                lifecycleExperience: experience
            )
            let routing = MemberHomePolicy.resolve(snapshot: snapshot)
            guard case .restricted = routing else {
                return XCTFail("Expected restricted for \(String(describing: experience)), got \(routing)")
            }
        }
    }

    func testActiveMemberExposesOnlyAvailableDestinations() {
        let snapshot = SessionSnapshot(
            user: SessionUser(id: 4, name: "Anggota Aktif", email: "active@example.org"),
            abilities: ["profile:read", "member:read"],
            lifecycleExperience: "active"
        )

        let routing = MemberHomePolicy.resolve(
            snapshot: snapshot,
            availableDestinations: [.savings, .dues]
        )

        guard case .dashboard(let actions) = routing else {
            return XCTFail("Expected dashboard routing, got \(routing)")
        }
        XCTAssertEqual(Set(actions.map(\.id)), [.savings, .dues])
    }

    func testRupiahFormatterPreservesExactDecimalPrecision() {
        let largeExactAmount = Decimal(string: "9876543210123")!
        let formatted = RupiahFormatter.format(largeExactAmount)
        XCTAssertTrue(formatted.contains("9.876.543.210.123") || formatted.contains("9,876,543,210,123"))
    }
}
