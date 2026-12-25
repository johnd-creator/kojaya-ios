import XCTest
@testable import KojayaCore

private actor CallCounter {
    private(set) var count = 0

    func increment() -> Int {
        count += 1
        return count
    }
}

private final class ControlledLoginService: LoginService, @unchecked Sendable {
    private let counter = CallCounter()
    private let handler: @Sendable (MemberLogin) async throws -> LoginResponse

    init(handler: @escaping @Sendable (MemberLogin) async throws -> LoginResponse) {
        self.handler = handler
    }

    var callCount: Int {
        get async { await counter.count }
    }

    func login(_ request: MemberLogin) async throws -> LoginResponse {
        _ = await counter.increment()
        return try await handler(request)
    }
}

private actor Gate {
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

@MainActor
final class MemberLoginViewModelTests: XCTestCase {
    func testValidationFailureDoesNotCallService() async {
        let service = ControlledLoginService { _ in
            throw LoginServiceError.unavailable
        }
        let viewModel = MemberLoginViewModel(service: service)
        viewModel.email = "bukan-email"
        viewModel.password = "demo"

        viewModel.submit()

        XCTAssertEqual(viewModel.fieldIssue, .invalidEmail)
        XCTAssertEqual(viewModel.state, .idle)
        let calls = await service.callCount
        XCTAssertEqual(calls, 0)
    }

    func testSuccessfulSimulationClearsPasswordAndSetsSucceededState() async throws {
        let service = SimulatedLoginService(scenario: .success, delayNanoseconds: 0)
        let viewModel = MemberLoginViewModel(service: service)
        viewModel.email = "demo@example.org"
        viewModel.password = "contoh-fiktif"

        viewModel.submit()
        try await waitUntilIdleOrSettled(viewModel)

        XCTAssertEqual(viewModel.password, "")
        guard case .succeeded(let response) = viewModel.state else {
            return XCTFail("Expected succeeded state, got \(viewModel.state)")
        }
        XCTAssertEqual(response.token, "fixture-only")
        XCTAssertEqual(response.user?.email, "demo@example.org")
    }

    func testInvalidCredentialsAndTimeoutExposeIndonesianRetryableErrors() async throws {
        let invalidViewModel = MemberLoginViewModel(
            service: SimulatedLoginService(scenario: .invalidCredentials, delayNanoseconds: 0)
        )
        invalidViewModel.email = "demo@example.org"
        invalidViewModel.password = "salah"

        invalidViewModel.submit()
        try await waitUntilIdleOrSettled(invalidViewModel)
        XCTAssertEqual(invalidViewModel.failureMessage, LoginServiceError.invalidCredentials.userMessage)

        let timeoutViewModel = MemberLoginViewModel(
            service: SimulatedLoginService(scenario: .timeout, delayNanoseconds: 0)
        )
        timeoutViewModel.email = "demo@example.org"
        timeoutViewModel.password = "salah"

        timeoutViewModel.submit()
        try await waitUntilIdleOrSettled(timeoutViewModel)
        XCTAssertEqual(timeoutViewModel.failureMessage, LoginServiceError.timeout.userMessage)
    }

    func testDoubleSubmitInvokesServiceOnlyOnce() async throws {
        let gate = Gate()
        let service = ControlledLoginService { request in
            await gate.wait()
            return try LoginResponse(
                token: "fixture-only",
                user: SessionUser(id: 1, name: "Anggota Demo", email: request.email)
            )
        }
        let viewModel = MemberLoginViewModel(service: service)
        viewModel.email = "demo@example.org"
        viewModel.password = "contoh-fiktif"

        viewModel.submit()
        viewModel.submit()
        XCTAssertTrue(viewModel.isLoading)

        await gate.open()
        try await waitUntilIdleOrSettled(viewModel)

        let calls = await service.callCount
        XCTAssertEqual(calls, 1)
        XCTAssertTrue(viewModel.isShowingSuccess)
    }

    func testLateResponseAfterCancelDoesNotUpdateClosedScreenState() async throws {
        let gate = Gate()
        let service = ControlledLoginService { request in
            await gate.wait()
            return try LoginResponse(
                token: "fixture-late",
                user: SessionUser(id: 1, name: "Anggota Demo", email: request.email)
            )
        }
        let viewModel = MemberLoginViewModel(service: service)
        viewModel.email = "demo@example.org"
        viewModel.password = "contoh-fiktif"

        viewModel.submit()
        XCTAssertTrue(viewModel.isLoading)

        viewModel.cancel()
        XCTAssertEqual(viewModel.state, .idle)

        await gate.open()
        try await Task.sleep(nanoseconds: 50_000_000)

        XCTAssertEqual(viewModel.state, .idle)
        XCTAssertEqual(viewModel.password, "contoh-fiktif")
    }

    private func waitUntilIdleOrSettled(_ viewModel: MemberLoginViewModel) async throws {
        for _ in 0..<100 {
            if !viewModel.isLoading {
                return
            }
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        XCTFail("Timed out waiting for view model to settle.")
    }
}
