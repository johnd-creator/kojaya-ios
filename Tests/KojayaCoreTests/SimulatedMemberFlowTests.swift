import XCTest
@testable import KojayaCore

@MainActor
final class SimulatedMemberFlowTests: XCTestCase {
    func testSimulatedLoginTransitionsToActiveDashboardWithAllActions() async throws {
        let tokenStore = InMemoryTokenStore()
        let loginService = SimulatedMemberFixtures.makeLoginService(
            scenario: .success,
            delayNanoseconds: 0,
            tokenStore: tokenStore
        )
        let request = try MemberLogin(email: "demo@example.org", password: "contoh-fiktif")
        let response = try await loginService.login(request)

        XCTAssertEqual(try tokenStore.readToken(), "fixture-only")

        let controller = MemberSessionController(
            tokenStore: tokenStore,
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

    /// Regression test (P1): simulation login must persist the token into
    /// `InMemoryTokenStore` so loading dashboard and member features never
    /// falsely expires the session, and logout + re-login clears prior state.
    func testSimulationLoginDashboardMemberFeaturesLogoutAndRelogin() async throws {
        let tokenStore = InMemoryTokenStore()
        let loginService = SimulatedMemberFixtures.makeLoginService(
            scenario: .success,
            delayNanoseconds: 0,
            tokenStore: tokenStore
        )
        let controller = MemberSessionController(
            tokenStore: tokenStore,
            sessionService: SimulatedSessionService(),
            memberDataService: SimulatedMemberDataService()
        )
        let featureStore = MemberFeatureStore(
            dataService: SimulatedMemberDataService(),
            tokenProvider: { [weak controller] in controller?.activeToken() },
            onUnauthorized: { [weak controller] in controller?.expireSession() }
        )

        // 1. Login
        let firstResponse = try await loginService.login(
            try MemberLogin(email: "demo@example.org", password: "contoh-fiktif")
        )
        controller.didAuthenticate(with: firstResponse)
        guard case .active(let firstSnapshot) = controller.status,
              case .dashboard(let actions) = MemberHomePolicy.resolve(snapshot: firstSnapshot) else {
            return XCTFail("Expected active dashboard after first login, got \(controller.status)")
        }
        XCTAssertNotNil(try tokenStore.readToken())

        // 2. Dashboard + member features load without expiring session
        await featureStore.loadHome(snapshot: firstSnapshot, actions: actions)
        await featureStore.loadSavings()
        await featureStore.loadDues()
        await featureStore.loadPayments()
        await featureStore.loadStore()
        await featureStore.loadCoffee()

        guard case .active = controller.status else {
            return XCTFail("Session unexpectedly left active state: \(controller.status)")
        }
        guard case .ready = featureStore.homeState,
              case .ready = featureStore.savingsState,
              case .ready = featureStore.duesState,
              case .ready = featureStore.paymentsState,
              case .ready = featureStore.storeState,
              case .ready = featureStore.coffeeState else {
            return XCTFail("Expected all loaded simulation features to reach ready state.")
        }

        // 3. Logout wipes token and all cached feature state
        featureStore.reset()
        let logoutResult = await controller.logout()
        XCTAssertTrue(logoutResult.remoteRevocationConfirmed)
        XCTAssertEqual(controller.status, .signedOut)
        XCTAssertNil(try tokenStore.readToken())
        XCTAssertEqual(featureStore.homeState, .loading)
        XCTAssertEqual(featureStore.savingsState, .loading)

        // 4. Re-login with a second email succeeds cleanly without old state
        let secondResponse = try await loginService.login(
            try MemberLogin(email: "kedua@example.org", password: "contoh-fiktif")
        )
        controller.didAuthenticate(with: secondResponse)
        guard case .active(let secondSnapshot) = controller.status else {
            return XCTFail("Expected active session after re-login, got \(controller.status)")
        }
        XCTAssertEqual(secondSnapshot.user.email, "kedua@example.org")
        XCTAssertNotNil(try tokenStore.readToken())

        await featureStore.loadHome(snapshot: secondSnapshot, actions: actions)
        guard case .active = controller.status,
              case .ready = featureStore.homeState else {
            return XCTFail("Expected dashboard to stay active and ready after re-login.")
        }
    }

    func testSimulatedLoginFailsClosedWhenTokenStorageFails() async throws {
        let failingStore = InMemoryTokenStore(saveFailure: .storageFailure(status: -25291))
        let loginService = SimulatedMemberFixtures.makeLoginService(
            scenario: .success,
            delayNanoseconds: 0,
            tokenStore: failingStore
        )

        do {
            _ = try await loginService.login(
                try MemberLogin(email: "demo@example.org", password: "contoh-fiktif")
            )
            XCTFail("Expected tokenStorageFailed when token store fails.")
        } catch let error as LoginServiceError {
            XCTAssertEqual(error, .tokenStorageFailed)
        }
        XCTAssertNil(try failingStore.readToken())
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
