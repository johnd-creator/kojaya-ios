import XCTest
@testable import KojayaCore

private actor RequestRecorder {
    private(set) var requests: [URLRequest] = []

    func record(_ request: URLRequest) {
        requests.append(request)
    }

    var count: Int { requests.count }
    var last: URLRequest? { requests.last }
}

private final class StubHTTPClient: HTTPClient, @unchecked Sendable {
    private let recorder = RequestRecorder()
    private let handler: @Sendable (URLRequest) async throws -> (Data, URLResponse)

    init(handler: @escaping @Sendable (URLRequest) async throws -> (Data, URLResponse)) {
        self.handler = handler
    }

    var requestCount: Int {
        get async { await recorder.count }
    }

    var lastRequest: URLRequest? {
        get async { await recorder.last }
    }

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        await recorder.record(request)
        return try await handler(request)
    }
}

final class URLSessionLoginServiceTests: XCTestCase {
    private func makeEnvironment() throws -> QAEnvironment {
        try QAEnvironment(rawBaseURL: "https://qa.example.org", allowedHosts: ["qa.example.org"])
    }

    private func httpResponse(statusCode: Int, url: URL) -> HTTPURLResponse {
        HTTPURLResponse(url: url, statusCode: statusCode, httpVersion: nil, headerFields: nil)!
    }

    func testSuccessSavesTokenAndSendsMinimalMemberPayload() async throws {
        let env = try makeEnvironment()
        let store = InMemoryTokenStore()
        let fixture = """
        {"token_type":"Bearer","token":"qa-fixture-token","abilities":["profile:read"],"user":{"id":1,"name":"Anggota QA","email":"qa@example.org"},"member_status":"active"}
        """
        let client = StubHTTPClient { req in
            (Data(fixture.utf8), self.httpResponse(statusCode: 200, url: req.url!))
        }
        let service = URLSessionLoginService(environment: env, httpClient: client, tokenStore: store)
        let login = try MemberLogin(email: "qa@example.org", password: "dummy-password")

        let result = try await service.login(login)

        XCTAssertEqual(result.token, "qa-fixture-token")
        XCTAssertEqual(try store.readToken(), "qa-fixture-token")
        let count = await client.requestCount
        XCTAssertEqual(count, 1)
        let sent = await client.lastRequest
        XCTAssertEqual(sent?.httpMethod, "POST")
        XCTAssertEqual(sent?.url?.absoluteString, "https://qa.example.org/api/auth/login")
        XCTAssertEqual(sent?.value(forHTTPHeaderField: "Accept"), "application/json")
        XCTAssertEqual(sent?.value(forHTTPHeaderField: "Content-Type"), "application/json")
        let body = try JSONDecoder().decode([String: String].self, from: sent?.httpBody ?? Data())
        XCTAssertEqual(body, ["email": "qa@example.org", "password": "dummy-password", "app": "member"])
    }

    func testCorruptedJSONAndSessionTokenObjectFailWithoutSavingToken() async throws {
        let env = try makeEnvironment()
        let payloads = [
            "{not-json",
            #"{"token_type":"Bearer","token":"","abilities":[]}"#,
            #"{"user":{"id":1,"name":"A","email":"a@example.org"},"token":{"abilities":["profile:read"]}}"#
        ]

        for payload in payloads {
            let store = InMemoryTokenStore()
            let client = StubHTTPClient { req in
                (Data(payload.utf8), self.httpResponse(statusCode: 200, url: req.url!))
            }
            let service = URLSessionLoginService(environment: env, httpClient: client, tokenStore: store)
            let login = try MemberLogin(email: "qa@example.org", password: "dummy-password")

            do {
                _ = try await service.login(login)
                XCTFail("Expected invalidResponse for payload: \(payload)")
            } catch let error as LoginServiceError {
                XCTAssertEqual(error, .invalidResponse)
            }
            XCTAssertNil(try store.readToken())
        }
    }

    func testKeychainSaveFailureBlocksLoginSuccess() async throws {
        let env = try makeEnvironment()
        let failingStore = InMemoryTokenStore(saveFailure: .storageFailure(status: -25291))
        let fixture = #"{"token_type":"Bearer","token":"qa-fixture-token","abilities":[]}"#
        let client = StubHTTPClient { req in
            (Data(fixture.utf8), self.httpResponse(statusCode: 200, url: req.url!))
        }
        let service = URLSessionLoginService(environment: env, httpClient: client, tokenStore: failingStore)
        let login = try MemberLogin(email: "qa@example.org", password: "dummy-password")

        do {
            _ = try await service.login(login)
            XCTFail("Expected tokenStorageFailed")
        } catch let error as LoginServiceError {
            XCTAssertEqual(error, .tokenStorageFailed)
        }
        XCTAssertNil(try failingStore.readToken())
    }

    func testStatusCodeMappingAndNoAutomaticRetry() async throws {
        let env = try makeEnvironment()
        let cases: [(Int, LoginServiceError)] = [
            (403, .forbidden),
            (422, .invalidCredentials),
            (429, .rateLimited),
            (500, .unavailable)
        ]

        for (statusCode, expected) in cases {
            let store = InMemoryTokenStore()
            let client = StubHTTPClient { req in
                (Data(#"{"message":"secret detail"}"#.utf8), self.httpResponse(statusCode: statusCode, url: req.url!))
            }
            let service = URLSessionLoginService(environment: env, httpClient: client, tokenStore: store)
            let login = try MemberLogin(email: "qa@example.org", password: "dummy-password")

            do {
                _ = try await service.login(login)
                XCTFail("Expected \(expected) for status \(statusCode)")
            } catch let error as LoginServiceError {
                XCTAssertEqual(error, expected)
            }
            let count = await client.requestCount
            XCTAssertEqual(count, 1)
            XCTAssertNil(try store.readToken())
        }
    }

    func testTimeoutMapsToTimeoutWithoutRetrying() async throws {
        let env = try makeEnvironment()
        let store = InMemoryTokenStore()
        let client = StubHTTPClient { _ in
            throw URLError(.timedOut)
        }
        let service = URLSessionLoginService(environment: env, httpClient: client, tokenStore: store)
        let login = try MemberLogin(email: "qa@example.org", password: "dummy-password")

        do {
            _ = try await service.login(login)
            XCTFail("Expected timeout error")
        } catch let error as LoginServiceError {
            XCTAssertEqual(error, .timeout)
        }
        let count = await client.requestCount
        XCTAssertEqual(count, 1)
        XCTAssertNil(try store.readToken())
    }
}
