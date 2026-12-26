import XCTest
@testable import KojayaCore

private actor DataRequestLog {
    private(set) var requests: [URLRequest] = []

    func record(_ request: URLRequest) {
        requests.append(request)
    }

    var count: Int { requests.count }
    var last: URLRequest? { requests.last }
}

private final class StubDataHTTPClient: HTTPClient, @unchecked Sendable {
    private let log = DataRequestLog()
    private let handler: @Sendable (URLRequest) async throws -> (Data, URLResponse)

    init(handler: @escaping @Sendable (URLRequest) async throws -> (Data, URLResponse)) {
        self.handler = handler
    }

    var requestCount: Int {
        get async { await log.count }
    }

    var lastRequest: URLRequest? {
        get async { await log.last }
    }

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        await log.record(request)
        return try await handler(request)
    }
}

final class URLSessionMemberDataServiceTests: XCTestCase {
    func testAllHistoryRequestsSendPageAndDecodeBothLaravelShapes() async throws {
        let client = StubDataHTTPClient { request in
            let url = try XCTUnwrap(request.url)
            XCTAssertEqual(url.query, "page=2")
            XCTAssertEqual(request.httpMethod, "GET")
            let flat = url.path.hasSuffix("/ledger") || url.path.hasSuffix("/history")
            let fields = #""current_page":2,"last_page":3,"per_page":15,"total":31"#
            let body = flat ? #"{"data":[],\#(fields)}"# : #"{"data":[],"meta":{\#(fields)}}"#
            return (Data(body.utf8), self.response(200, for: url))
        }
        let service = URLSessionMemberDataService(environment: try makeEnvironment(), httpClient: client)
        let savings = try await service.fetchSavingsLedger(token: "demo", page: 2)
        let dues = try await service.fetchDuesInvoices(token: "demo", page: 2)
        let payments = try await service.fetchPayments(token: "demo", page: 2)
        let loans = try await service.fetchLoans(token: "demo", page: 2)
        let points = try await service.fetchPointsHistory(token: "demo", page: 2)
        let transactions = try await service.fetchUnifiedTransactions(token: "demo", page: 2)
        let notifications = try await service.fetchNotifications(token: "demo", page: 2)
        XCTAssertEqual([savings.currentPage, dues.currentPage, payments.currentPage,
                        loans.currentPage, points.currentPage], [2, 2, 2, 2, 2])
        XCTAssertEqual(transactions.meta?.lastPage, 3)
        XCTAssertEqual(notifications.meta?.currentPage, 2)
    }

    @MainActor
    func testPageTransitionAndLogoutReset() async throws {
        let store = MemberFeatureStore(dataService: SimulatedMemberDataService(),
                                       tokenProvider: { "demo" }, onUnauthorized: { XCTFail() })
        await store.loadTransactions()
        let first = store.transactionsState
        XCTAssertEqual(store.historyPages[.transactions]?.current, 1)
        await store.loadTransactions(number: 2)
        XCTAssertEqual(store.historyPages[.transactions]?.current, 2)
        XCTAssertNotEqual(first, store.transactionsState)
        store.reset()
        XCTAssertTrue(store.historyPages.isEmpty)
        XCTAssertEqual(store.transactionsState, .loading)
        XCTAssertThrowsError(try HistoryPage(requested: 2, current: 1, last: 3))
        XCTAssertThrowsError(try HistoryPage(requested: 3, current: 3, last: 2))
    }

    private func makeEnvironment() throws -> QAEnvironment {
        try QAEnvironment(rawBaseURL: "https://qa.example.org", allowedHosts: ["qa.example.org"])
    }

    private func response(_ status: Int, for url: URL) -> HTTPURLResponse {
        HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)!
    }

    func testFetchSavingsSummaryBuildsExpectedPathAndBearerHeader() async throws {
        let env = try makeEnvironment()
        let client = StubDataHTTPClient { req in
            let body = #"{"data":{"total_balance":"1250000.00","total_paid":1250000,"pending_invoices":0,"pending_invoice_amount":0}}"#
            return (Data(body.utf8), self.response(200, for: req.url!))
        }
        let service = URLSessionMemberDataService(environment: env, httpClient: client)

        let result = try await service.fetchSavingsSummary(token: "qa-token")

        XCTAssertEqual(result.data.totalBalance, Decimal(string: "1250000.00"))
        let last = await client.lastRequest
        XCTAssertEqual(last?.httpMethod, "GET")
        XCTAssertEqual(last?.url?.absoluteString, "https://qa.example.org/api/v1/member/savings/summary")
        XCTAssertEqual(last?.value(forHTTPHeaderField: "Authorization"), "Bearer qa-token")
        XCTAssertEqual(last?.value(forHTTPHeaderField: "Accept"), "application/json")
    }

    func testFetchStoreCatalogDecodesNestedDataItemsEnvelope() async throws {
        let env = try makeEnvironment()
        let client = StubDataHTTPClient { req in
            let body = #"{"data":{"categories":["Semua","Sembako"],"items":[{"id":"0195c8a2-7b3d-7e11-9c4f-2a6b8d10e4f2","name":"Beras 5kg","price":"68000","stock":4}]}}"#
            return (Data(body.utf8), self.response(200, for: req.url!))
        }
        let service = URLSessionMemberDataService(environment: env, httpClient: client)

        let result = try await service.fetchStoreCatalog(token: "qa-token")

        XCTAssertEqual(result.data.categories, ["Semua", "Sembako"])
        XCTAssertEqual(result.data.items.count, 1)
        XCTAssertEqual(result.data.items[0].id, "0195c8a2-7b3d-7e11-9c4f-2a6b8d10e4f2")
        XCTAssertEqual(result.data.items[0].price, Decimal(string: "68000"))
        XCTAssertTrue(result.data.items[0].isAvailable)
    }

    func testFetchCoffeeMenuAndPointsBalancePaths() async throws {
        let env = try makeEnvironment()
        let client = StubDataHTTPClient { req in
            if req.url!.path.hasSuffix("/coffee/menu") {
                return (Data(#"{"data":{"categories":["Semua"],"items":[]}}"#.utf8), self.response(200, for: req.url!))
            }
            return (Data(#"{"success":true,"data":{"total_points":100,"points_earned":100,"points_redeemed":0,"points_to_next_tier":50}}"#.utf8), self.response(200, for: req.url!))
        }
        let service = URLSessionMemberDataService(environment: env, httpClient: client)

        let coffee = try await service.fetchCoffeeMenu(token: "qa-token")
        XCTAssertTrue(coffee.data.items.isEmpty)
        let lastCoffee = await client.lastRequest
        XCTAssertEqual(lastCoffee?.url?.absoluteString, "https://qa.example.org/api/v1/member/coffee/menu")

        let points = try await service.fetchPointsBalance(token: "qa-token")
        XCTAssertEqual(points.data.totalPoints, 100)
        let lastPoints = await client.lastRequest
        XCTAssertEqual(lastPoints?.url?.absoluteString, "https://qa.example.org/api/v1/points/balance")
    }

    func testEmptyTokenRejectedWithoutNetworkCall() async throws {
        let env = try makeEnvironment()
        let client = StubDataHTTPClient { req in
            (Data(), self.response(200, for: req.url!))
        }
        let service = URLSessionMemberDataService(environment: env, httpClient: client)

        do {
            _ = try await service.fetchProfile(token: "   ")
            XCTFail("Expected unauthorized for blank token")
        } catch let error as MemberDataError {
            XCTAssertEqual(error, .unauthorized)
        }
        let count = await client.requestCount
        XCTAssertEqual(count, 0)
    }

    func testStatusMappingAndNoAutomaticRetry() async throws {
        let env = try makeEnvironment()
        let cases: [(Int, MemberDataError)] = [
            (401, .unauthorized),
            (403, .forbidden),
            (500, .unavailable)
        ]

        for (status, expected) in cases {
            let client = StubDataHTTPClient { req in
                (Data(), self.response(status, for: req.url!))
            }
            let service = URLSessionMemberDataService(environment: env, httpClient: client)
            do {
                _ = try await service.fetchLoans(token: "qa-token", page: 1)
                XCTFail("Expected \(expected) for status \(status)")
            } catch let error as MemberDataError {
                XCTAssertEqual(error, expected)
            }
            let count = await client.requestCount
            XCTAssertEqual(count, 1)
        }
    }

    func testTimeoutMapsToTimeoutWithoutRetry() async throws {
        let env = try makeEnvironment()
        let client = StubDataHTTPClient { _ in
            throw URLError(.timedOut)
        }
        let service = URLSessionMemberDataService(environment: env, httpClient: client)

        do {
            _ = try await service.fetchNotifications(token: "qa-token", page: 1)
            XCTFail("Expected timeout")
        } catch let error as MemberDataError {
            XCTAssertEqual(error, .timeout)
        }
        let count = await client.requestCount
        XCTAssertEqual(count, 1)
    }
}
