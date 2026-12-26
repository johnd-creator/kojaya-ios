import XCTest
@testable import KojayaCore

private actor SessionGate {
    private var isOpen = false
    private var continuation: CheckedContinuation<Void, Never>?

    func wait() async {
        if isOpen { return }
        await withCheckedContinuation { continuation in
            self.continuation = continuation
        }
    }

    func open() {
        isOpen = true
        continuation?.resume()
        continuation = nil
    }
}

private final class StubSessionService: SessionService, @unchecked Sendable {
    var fetchHandler: @Sendable (String) async throws -> SessionResponse
    var logoutHandler: @Sendable (String) async throws -> Void
    private(set) var fetchCount = 0
    private(set) var logoutCount = 0

    init(
        fetchHandler: @escaping @Sendable (String) async throws -> SessionResponse = { _ in
            SessionResponse(
                user: SessionUser(id: 1, name: "Anggota Demo", email: "demo@example.org"),
                token: SessionTokenMetadata(name: "Kojayaku Mobile", abilities: ["profile:read", "member:read"])
            )
        },
        logoutHandler: @escaping @Sendable (String) async throws -> Void = { _ in }
    ) {
        self.fetchHandler = fetchHandler
        self.logoutHandler = logoutHandler
    }

    func fetchSession(token: String) async throws -> SessionResponse {
        fetchCount += 1
        return try await fetchHandler(token)
    }

    func logout(token: String) async throws {
        logoutCount += 1
        try await logoutHandler(token)
    }
}

private final class StubRestoreDataService: MemberDataService, @unchecked Sendable {
    var dashboardHandler: @Sendable (String) async throws -> MemberDashboardResponse

    init(
        status: String? = "ACTIVE",
        validationStatus: String? = "ACTIVE",
        error: MemberDataError? = nil
    ) {
        self.dashboardHandler = { _ in
            if let error {
                throw error
            }
            return MemberDashboardResponse(
                data: MemberDashboardPayload(
                    member: MemberProfileDetails(
                        id: 1,
                        memberNo: "KJ-1",
                        name: "Anggota Demo",
                        email: "demo@example.org",
                        phone: nil,
                        address: nil,
                        status: status,
                        validationStatus: validationStatus,
                        joinedAt: nil,
                        membershipTypeLabel: nil,
                        bankName: nil,
                        bankAccountNumber: nil,
                        organization: nil
                    ),
                    summary: nil
                )
            )
        }
    }

    func fetchDashboard(token: String) async throws -> MemberDashboardResponse {
        try await dashboardHandler(token)
    }

    func fetchSavingsSummary(token: String) async throws -> SavingsSummaryResponse { throw MemberDataError.unavailable }
    func fetchSavingsLedger(token: String, page: Int) async throws -> SavingsLedgerPage { throw MemberDataError.unavailable }
    func fetchDuesInvoices(token: String, page: Int) async throws -> MemberInvoicePage { throw MemberDataError.unavailable }
    func fetchPayments(token: String, page: Int) async throws -> MemberPaymentPage { throw MemberDataError.unavailable }
    func fetchLoans(token: String, page: Int) async throws -> MemberLoanPage { throw MemberDataError.unavailable }
    func fetchPointsBalance(token: String) async throws -> PointsBalanceResponse { throw MemberDataError.unavailable }
    func fetchPointsHistory(token: String, page: Int) async throws -> PointHistoryPage { throw MemberDataError.unavailable }
    func fetchUnifiedTransactions(token: String, page: Int) async throws -> UnifiedTransactionsResponse { throw MemberDataError.unavailable }
    func fetchStoreCatalog(token: String) async throws -> MemberCatalogResponse { throw MemberDataError.unavailable }
    func fetchStoreAccountSummary(token: String) async throws -> MemberStoreAccountResponse { throw MemberDataError.unavailable }
    func fetchCoffeeMenu(token: String) async throws -> MemberCatalogResponse { throw MemberDataError.unavailable }
    func fetchProfile(token: String) async throws -> MemberProfileResponse { throw MemberDataError.unavailable }
    func fetchNotifications(token: String, page: Int) async throws -> MemberNotificationsResponse { throw MemberDataError.unavailable }
}

@MainActor
final class MemberSessionTests: XCTestCase {
    func testDecodeSessionEndpointResponseWithTokenObject() throws {
        let json = """
        {
          "user": {
            "id": 9,
            "name": "Anggota Sesi",
            "email": "sesi@example.org",
            "roles": ["member"],
            "employee_id": null,
            "cooperative_member_id": 15
          },
          "token": {
            "name": "Kojayaku Mobile",
            "abilities": ["profile:read", "member:read"],
            "token_app": "member",
            "token_version": 2
          }
        }
        """

        let response = try JSONDecoder().decode(SessionResponse.self, from: Data(json.utf8))

        XCTAssertEqual(response.user.id, 9)
        XCTAssertEqual(response.user.cooperativeMemberID, 15)
        XCTAssertEqual(response.token?.abilities, ["profile:read", "member:read"])
        XCTAssertEqual(response.token?.tokenApp, "member")
        XCTAssertEqual(response.token?.tokenVersion, 2)
    }

    func testRestoreWithoutStoredTokenSignsOutWithoutCallingService() async {
        let store = InMemoryTokenStore()
        let service = StubSessionService()
        let controller = MemberSessionController(
            tokenStore: store,
            sessionService: service,
            memberDataService: StubRestoreDataService()
        )

        await controller.restoreSession()

        XCTAssertEqual(controller.status, .signedOut)
        XCTAssertEqual(service.fetchCount, 0)
    }

    func testRestoreValidActiveMemberSessionBecomesActive() async {
        let store = InMemoryTokenStore(initialToken: "valid-token")
        let service = StubSessionService()
        let controller = MemberSessionController(
            tokenStore: store,
            sessionService: service,
            memberDataService: StubRestoreDataService(status: "ACTIVE", validationStatus: "ACTIVE")
        )

        await controller.restoreSession()

        guard case .active(let snapshot) = controller.status else {
            return XCTFail("Expected active session, got \(controller.status)")
        }
        XCTAssertEqual(snapshot.user.id, 1)
        XCTAssertEqual(snapshot.lifecycleExperience, MemberLifecycleExperience.active.rawValue)
    }

    func testRestorePendingMemberWithMemberReadRoutesToOnboardingNotDashboard() async {
        let store = InMemoryTokenStore(initialToken: "pending-token")
        let controller = MemberSessionController(
            tokenStore: store,
            sessionService: StubSessionService(),
            memberDataService: StubRestoreDataService(status: "PENDING", validationStatus: "PENDING")
        )

        await controller.restoreSession()

        guard case .active(let snapshot) = controller.status else {
            return XCTFail("Expected authenticated onboarding snapshot, got \(controller.status)")
        }
        let routing = MemberHomePolicy.resolve(snapshot: snapshot)
        XCTAssertEqual(routing, .onboarding(step: "waiting_admin_acceptance"))
    }

    func testRestoreBlockedOrMissingStatusRestrictsAccessEvenWithMemberRead() async {
        let blockedController = MemberSessionController(
            tokenStore: InMemoryTokenStore(initialToken: "blocked-token"),
            sessionService: StubSessionService(),
            memberDataService: StubRestoreDataService(status: "SUSPENDED", validationStatus: "ACTIVE")
        )
        await blockedController.restoreSession()
        guard case .restricted = blockedController.status else {
            return XCTFail("Expected restricted for blocked member, got \(blockedController.status)")
        }

        let noDataServiceController = MemberSessionController(
            tokenStore: InMemoryTokenStore(initialToken: "token"),
            sessionService: StubSessionService(),
            memberDataService: nil
        )
        await noDataServiceController.restoreSession()
        guard case .restricted = noDataServiceController.status else {
            return XCTFail("Expected fail-closed restricted without memberDataService")
        }
    }

    func testRestoreWithEmptyAbilitiesRestrictsAccess() async {
        let store = InMemoryTokenStore(initialToken: "limited-token")
        let service = StubSessionService(fetchHandler: { _ in
            SessionResponse(
                user: SessionUser(id: 2, name: "Terbatas", email: "limited@example.org"),
                token: SessionTokenMetadata(name: "Mobile", abilities: [])
            )
        })
        let controller = MemberSessionController(
            tokenStore: store,
            sessionService: service,
            memberDataService: StubRestoreDataService()
        )

        await controller.restoreSession()

        guard case .restricted(let user, _) = controller.status else {
            return XCTFail("Expected restricted session, got \(controller.status)")
        }
        XCTAssertEqual(user?.id, 2)
    }

    func testRestoreUnauthorizedClearsTokenAndExpiresSession() async throws {
        let store = InMemoryTokenStore(initialToken: "expired-token")
        let service = StubSessionService(fetchHandler: { _ in
            throw SessionServiceError.unauthorized
        })
        let controller = MemberSessionController(
            tokenStore: store,
            sessionService: service,
            memberDataService: StubRestoreDataService()
        )

        await controller.restoreSession()

        XCTAssertNil(try store.readToken())
        guard case .expired = controller.status else {
            return XCTFail("Expected expired session, got \(controller.status)")
        }
    }

    func testRestoreDashboardUnauthorizedExpiresSessionAndClearsToken() async throws {
        let store = InMemoryTokenStore(initialToken: "expired-dashboard-token")
        let controller = MemberSessionController(
            tokenStore: store,
            sessionService: StubSessionService(),
            memberDataService: StubRestoreDataService(error: .unauthorized)
        )

        await controller.restoreSession()

        XCTAssertNil(try store.readToken())
        guard case .expired = controller.status else {
            return XCTFail("Expected expired on dashboard 401, got \(controller.status)")
        }
    }

    func testRestoreForbiddenAndOfflineNeverExposeActiveSession() async {
        let forbiddenController = MemberSessionController(
            tokenStore: InMemoryTokenStore(initialToken: "forbidden-token"),
            sessionService: StubSessionService(fetchHandler: { _ in
                throw SessionServiceError.forbidden
            }),
            memberDataService: StubRestoreDataService()
        )
        await forbiddenController.restoreSession()
        guard case .restricted = forbiddenController.status else {
            return XCTFail("Expected restricted on 403, got \(forbiddenController.status)")
        }

        let offlineController = MemberSessionController(
            tokenStore: InMemoryTokenStore(initialToken: "offline-token"),
            sessionService: StubSessionService(fetchHandler: { _ in
                throw SessionServiceError.offline
            }),
            memberDataService: StubRestoreDataService()
        )
        await offlineController.restoreSession()
        guard case .offline = offlineController.status else {
            return XCTFail("Expected offline state, got \(offlineController.status)")
        }
    }

    func testLogoutClearsLocalStateAndReportsUnconfirmedRemoteRevocation() async throws {
        let store = InMemoryTokenStore(initialToken: "active-token")
        let service = StubSessionService(logoutHandler: { _ in
            throw SessionServiceError.offline
        })
        let controller = MemberSessionController(
            tokenStore: store,
            sessionService: service,
            memberDataService: StubRestoreDataService()
        )

        let result = await controller.logout()

        XCTAssertNil(try store.readToken())
        XCTAssertEqual(controller.status, .signedOut)
        XCTAssertFalse(result.remoteRevocationConfirmed)
        XCTAssertNotNil(controller.lastLogoutNotice)
    }

    func testLateLogoutFailureDoesNotChangeNewAccount() async throws {
        let started = SessionGate()
        let finish = SessionGate()
        let store = InMemoryTokenStore(initialToken: "old-fixture")
        let service = StubSessionService(logoutHandler: { _ in
            await started.open()
            await finish.wait()
            throw SessionServiceError.offline
        })
        let controller = MemberSessionController(tokenStore: store, sessionService: service)
        let logout = Task { await controller.logout() }
        await started.wait()
        XCTAssertNil(try store.readToken())
        try store.saveToken("new-fixture")
        controller.didAuthenticate(with: try LoginResponse(
            token: "new-fixture", abilities: ["member:read"],
            user: SessionUser(id: 2, name: "Demo", email: "new@example.org"),
            memberStatus: "ACTIVE", validationStatus: "ACTIVE"
        ))
        await finish.open()
        let result = await logout.value
        XCTAssertFalse(result.remoteRevocationConfirmed)
        XCTAssertNil(controller.lastLogoutNotice)
        XCTAssertEqual(controller.activeToken(), "new-fixture")
    }

    func testLogoutReportsStorageFailuresWithoutExposingResidualToken() async {
        struct FailingStore: TokenStore {
            let failsRead: Bool
            func saveToken(_ token: String) throws {}
            func readToken() throws -> String? {
                if failsRead { throw TokenStoreError.encodingFailed }
                return "residual-fixture"
            }
            func deleteToken() throws { throw TokenStoreError.storageFailure(status: -1) }
        }
        for failsRead in [true, false] {
            let service = StubSessionService()
            let controller = MemberSessionController(
                tokenStore: FailingStore(failsRead: failsRead), sessionService: service
            )
            let result = await controller.logout()
            XCTAssertEqual(result.remoteRevocationConfirmed, !failsRead)
            XCTAssertEqual(service.logoutCount, failsRead ? 0 : 1)
            XCTAssertNotNil(controller.lastLogoutNotice)
            XCTAssertNil(controller.activeToken())
            XCTAssertEqual(controller.status, .signedOut)
        }
    }

    func testDashboardCannotReuseOldActiveStatusWhenVerificationIsMissing() async {
        let service = StubRestoreDataService()
        service.dashboardHandler = { _ in
            MemberDashboardResponse(data: MemberDashboardPayload(
                member: nil,
                summary: MemberDashboardSummary(savingsBalance: 10, pendingInvoices: 0,
                                                loanOutstanding: 0, unreadNotifications: 0)
            ))
        }
        let store = MemberFeatureStore(dataService: service, tokenProvider: { "fixture" },
                                       onUnauthorized: { XCTFail("Unexpected expiry") })
        let snapshot = SessionSnapshot(
            user: SessionUser(id: 1, name: "Demo", email: "demo@example.org"),
            abilities: ["member:read"], memberStatus: "ACTIVE", validationStatus: "ACTIVE"
        )
        await store.loadHome(snapshot: snapshot, actions: [])
        guard case .restricted = store.homeState else {
            return XCTFail("Missing verification must hide financial data")
        }
    }

    func testDashboardDistinguishesZeroFromMissingOrNullAmounts() throws {
        let valid = #"{"savings_balance":"0.00","loan_outstanding":0,"pending_invoices":0}"#
        let summary = try JSONDecoder().decode(MemberDashboardSummary.self, from: Data(valid.utf8))
        XCTAssertEqual(summary.savingsBalance, 0)
        XCTAssertEqual(summary.loanOutstanding, 0)
        for key in ["savings_balance", "loan_outstanding", "pending_invoices"] {
            var fields = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(valid.utf8)) as? [String: Any])
            fields.removeValue(forKey: key)
            let missing = try JSONSerialization.data(withJSONObject: fields)
            XCTAssertThrowsError(try JSONDecoder().decode(MemberDashboardSummary.self, from: missing), key)
            fields[key] = NSNull()
            let null = try JSONSerialization.data(withJSONObject: fields)
            XCTAssertThrowsError(try JSONDecoder().decode(MemberDashboardSummary.self, from: null), key)
        }
    }

    func testUnknownLifecycleStatusRestrictsAccess() throws {
        let controller = MemberSessionController(
            tokenStore: InMemoryTokenStore(),
            sessionService: StubSessionService(),
            memberDataService: StubRestoreDataService()
        )
        let response = try LoginResponse(
            token: "fixture-token",
            abilities: ["member:read"],
            user: SessionUser(id: 3, name: "Status Baru", email: "new@example.org"),
            lifecycleExperience: "future_unknown_state"
        )

        controller.didAuthenticate(with: response)

        guard case .restricted(let user, _) = controller.status else {
            return XCTFail("Expected restricted for unknown lifecycle, got \(controller.status)")
        }
        XCTAssertEqual(user?.id, 3)
    }

    func testLateRestoreFromOldAccountDoesNotOverwriteNewAccount() async throws {
        let gate = SessionGate()
        let started = SessionGate()
        let store = InMemoryTokenStore(initialToken: "old-token")
        let service = StubSessionService(fetchHandler: { _ in
            await started.open()
            await gate.wait()
            return SessionResponse(
                user: SessionUser(id: 1, name: "Akun Lama", email: "old@example.org"),
                token: SessionTokenMetadata(name: "Mobile", abilities: ["member:read"])
            )
        })
        let controller = MemberSessionController(
            tokenStore: store,
            sessionService: service,
            memberDataService: StubRestoreDataService()
        )

        let restoreTask = Task {
            await controller.restoreSession()
        }
        await started.wait()

        let newAccountResponse = try LoginResponse(
            token: "new-token",
            abilities: ["member:read"],
            user: SessionUser(id: 2, name: "Akun Baru", email: "new@example.org"),
            memberStatus: "ACTIVE",
            validationStatus: "ACTIVE",
            lifecycleExperience: "ACTIVE"
        )
        controller.didAuthenticate(with: newAccountResponse)

        await gate.open()
        await restoreTask.value

        guard case .active(let snapshot) = controller.status else {
            return XCTFail("Expected active new account, got \(controller.status)")
        }
        XCTAssertEqual(snapshot.user.id, 2)
        XCTAssertEqual(snapshot.user.email, "new@example.org")
    }
}
