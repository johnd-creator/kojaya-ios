import XCTest
@testable import KojayaCore

@MainActor
final class SimulatedMemberFlowTests: XCTestCase {
    func testSimulatedLoginTransitionsToActiveDashboardWithAllActions() async throws {
        let loginService = SimulatedMemberFixtures.makeLoginService(
            scenario: .success,
            delayNanoseconds: 0
        )
        let request = try MemberLogin(email: "demo@example.org", password: "contoh-fiktif")
        let response = try await loginService.login(request)

        let controller = MemberSessionController(
            tokenStore: InMemoryTokenStore(),
            sessionService: SimulatedSessionService(),
            memberDataService: SimulatedMemberDataService()
        )
        controller.didAuthenticate(with: response)

        guard case .active(let snapshot) = controller.status else {
            return XCTFail("Expected active session, got \(controller.status)")
        }

        let routing = MemberHomePolicy.resolve(snapshot: snapshot)
        guard case .dashboard(let actions) = routing else {
            return XCTFail("Expected dashboard routing, got \(routing)")
        }
        XCTAssertEqual(actions.count, HomeQuickAction.allActions.count)
    }

    func testSimulatedLogoutReturnsToSignedOutAndClearsToken() async throws {
        let tokenStore = InMemoryTokenStore(initialToken: "fixture-only")
        let controller = MemberSessionController(
            tokenStore: tokenStore,
            sessionService: SimulatedSessionService(),
            memberDataService: SimulatedMemberDataService()
        )

        await controller.restoreSession()
        guard case .active = controller.status else {
            return XCTFail("Expected active session after restore, got \(controller.status)")
        }

        let result = await controller.logout()
        XCTAssertTrue(result.remoteRevocationConfirmed)
        XCTAssertEqual(controller.status, .signedOut)
        XCTAssertNil(try tokenStore.readToken())
    }

    func testSimulatedFixturesUseExactDecimalsAndMaskBankAccount() {
        XCTAssertEqual(SimulatedMemberFixtures.savingsSummary.totalBalance, Decimal(string: "1250000"))
        XCTAssertEqual(SimulatedMemberFixtures.storeCreditAccount.balance, Decimal(string: "150000"))

        let bundle = SimulatedMemberFixtures.profileBundle(
            for: SessionUser(id: 1, name: "Anggota Demo", email: "demo@example.org")
        )
        XCTAssertEqual(bundle.member?.maskedBankAccountNumber, "••••••7890")
    }
}
