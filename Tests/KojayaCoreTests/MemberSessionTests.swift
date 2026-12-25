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
        let controller = MemberSessionController(tokenStore: store, sessionService: service)

        await controller.restoreSession()

        XCTAssertEqual(controller.status, .signedOut)
        XCTAssertEqual(service.fetchCount, 0)
    }

    func testRestoreValidMemberSessionBecomesActive() async {
        let store = InMemoryTokenStore(initialToken: "valid-token")
        let service = StubSessionService()
        let controller = MemberSessionController(tokenStore: store, sessionService: service)

        await controller.restoreSession()

        guard case .active(let snapshot) = controller.status else {
            return XCTFail("Expected active session, got \(controller.status)")
        }
        XCTAssertEqual(snapshot.user.id, 1)
        XCTAssertTrue(snapshot.canReadMember)
    }

    func testRestoreWithEmptyAbilitiesRestrictsAccess() async {
        let store = InMemoryTokenStore(initialToken: "limited-token")
        let service = StubSessionService(fetchHandler: { _ in
            SessionResponse(
                user: SessionUser(id: 2, name: "Terbatas", email: "limited@example.org"),
                token: SessionTokenMetadata(name: "Mobile", abilities: [])
            )
        })
        let controller = MemberSessionController(tokenStore: store, sessionService: service)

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
        let controller = MemberSessionController(tokenStore: store, sessionService: service)

        await controller.restoreSession()

        XCTAssertNil(try store.readToken())
        guard case .expired = controller.status else {
            return XCTFail("Expected expired session, got \(controller.status)")
        }
    }

    func testRestoreForbiddenAndOfflineNeverExposeActiveSession() async {
        let forbiddenController = MemberSessionController(
            tokenStore: InMemoryTokenStore(initialToken: "forbidden-token"),
            sessionService: StubSessionService(fetchHandler: { _ in
                throw SessionServiceError.forbidden
            })
        )
        await forbiddenController.restoreSession()
        guard case .restricted = forbiddenController.status else {
            return XCTFail("Expected restricted on 403, got \(forbiddenController.status)")
        }

        let offlineController = MemberSessionController(
            tokenStore: InMemoryTokenStore(initialToken: "offline-token"),
            sessionService: StubSessionService(fetchHandler: { _ in
                throw SessionServiceError.offline
            })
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
        let controller = MemberSessionController(tokenStore: store, sessionService: service)

        let result = await controller.logout()

        XCTAssertNil(try store.readToken())
        XCTAssertEqual(controller.status, .signedOut)
        XCTAssertFalse(result.remoteRevocationConfirmed)
        XCTAssertNotNil(controller.lastLogoutNotice)
    }

    func testUnknownLifecycleStatusRestrictsAccess() throws {
        let controller = MemberSessionController(
            tokenStore: InMemoryTokenStore(),
            sessionService: StubSessionService()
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
        let store = InMemoryTokenStore(initialToken: "old-token")
        let service = StubSessionService(fetchHandler: { _ in
            await gate.wait()
            return SessionResponse(
                user: SessionUser(id: 1, name: "Akun Lama", email: "old@example.org"),
                token: SessionTokenMetadata(name: "Mobile", abilities: ["member:read"])
            )
        })
        let controller = MemberSessionController(tokenStore: store, sessionService: service)

        let restoreTask = Task {
            await controller.restoreSession()
        }
        try await Task.sleep(nanoseconds: 20_000_000)

        let newAccountResponse = try LoginResponse(
            token: "new-token",
            abilities: ["member:read"],
            user: SessionUser(id: 2, name: "Akun Baru", email: "new@example.org"),
            lifecycleExperience: "active"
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
