import Foundation

/// Safe error categories for read-only member API requests (P06A-P06D).
enum MemberDataError: Error, Equatable, Sendable {
    case unauthorized
    case forbidden
    case timeout
    case offline
    case invalidResponse
    case unavailable

    var userMessage: String {
        switch self {
        case .unauthorized:
            return "Sesi telah berakhir. Silakan masuk kembali."
        case .forbidden:
            return "Akses ke fitur ini dibatasi untuk akun Anda."
        case .timeout:
            return "Permintaan terlalu lama. Periksa koneksi lalu coba lagi."
        case .offline:
            return "Tidak ada koneksi ke server. Periksa jaringan lalu coba lagi."
        case .invalidResponse:
            return "Data dari server belum dapat dibaca."
        case .unavailable:
            return "Layanan sedang tidak tersedia. Silakan coba lagi."
        }
    }
}

/// Wrapper matching Laravel `{"data": {"categories": [...], "items": [...]}}` catalog responses.
struct MemberCatalogPayload: Decodable, Equatable, Sendable {
    let categories: [String]
    let items: [MemberCatalogItem]

    init(categories: [String] = [], items: [MemberCatalogItem] = []) {
        self.categories = categories
        self.items = items
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        categories = try container.decodeIfPresent([String].self, forKey: .categories) ?? []
        items = try container.decodeIfPresent([MemberCatalogItem].self, forKey: .items) ?? []
    }

    enum CodingKeys: String, CodingKey {
        case categories
        case items
    }
}

struct MemberCatalogResponse: Decodable, Equatable, Sendable {
    let data: MemberCatalogPayload
}

/// Wrapper matching paginated or array notification responses.
struct MemberNotificationsResponse: Decodable, Equatable, Sendable {
    let data: [MemberNotificationItem]
    let meta: LaravelPaginationMeta?

    init(data: [MemberNotificationItem], meta: LaravelPaginationMeta? = nil) {
        self.data = data
        self.meta = meta
    }
}

/// Read-only member data boundary covering P06A-P06D GET endpoints.
///
/// Write and financial mutation flows remain intentionally excluded from this protocol.
protocol MemberDataService: Sendable {
    func fetchDashboard(token: String) async throws -> MemberDashboardResponse
    func fetchSavingsSummary(token: String) async throws -> SavingsSummaryResponse
    func fetchSavingsLedger(token: String, page: Int) async throws -> SavingsLedgerPage
    func fetchDuesInvoices(token: String, page: Int) async throws -> MemberInvoicePage
    func fetchPayments(token: String, page: Int) async throws -> MemberPaymentPage
    func fetchLoans(token: String, page: Int) async throws -> MemberLoanPage
    func fetchPointsBalance(token: String) async throws -> PointsBalanceResponse
    func fetchPointsHistory(token: String, page: Int) async throws -> PointHistoryPage
    func fetchUnifiedTransactions(token: String, page: Int) async throws -> UnifiedTransactionsResponse
    func fetchStoreCatalog(token: String) async throws -> MemberCatalogResponse
    func fetchStoreAccountSummary(token: String) async throws -> MemberStoreAccountResponse
    func fetchCoffeeMenu(token: String) async throws -> MemberCatalogResponse
    func fetchProfile(token: String) async throws -> MemberProfileResponse
    func fetchNotifications(token: String, page: Int) async throws -> MemberNotificationsResponse
}

/// URLSession-backed read-only member data service restricted to an allowlisted QA host.
///
/// - Never logs Authorization headers, Bearer tokens, or private response bodies.
/// - Never retries automatically after timeout or failure.
final class URLSessionMemberDataService: MemberDataService, @unchecked Sendable {
    private let environment: QAEnvironment
    private let httpClient: any HTTPClient
    private let timeoutInterval: TimeInterval
    private let decoder = JSONDecoder()

    init(
        environment: QAEnvironment,
        httpClient: any HTTPClient = URLSession.shared,
        timeoutInterval: TimeInterval = 15
    ) {
        self.environment = environment
        self.httpClient = httpClient
        self.timeoutInterval = timeoutInterval
    }

    func fetchDashboard(token: String) async throws -> MemberDashboardResponse {
        try await get(path: ["member", "dashboard"], token: token)
    }

    func fetchSavingsSummary(token: String) async throws -> SavingsSummaryResponse {
        try await get(path: ["member", "savings", "summary"], token: token)
    }

    func fetchSavingsLedger(token: String, page: Int) async throws -> SavingsLedgerPage {
        try await get(path: ["member", "savings", "ledger"], token: token, page: page)
    }

    func fetchDuesInvoices(token: String, page: Int) async throws -> MemberInvoicePage {
        try await get(path: ["member", "dues", "invoices"], token: token, page: page)
    }

    func fetchPayments(token: String, page: Int) async throws -> MemberPaymentPage {
        try await get(path: ["member", "payments"], token: token, page: page)
    }

    func fetchLoans(token: String, page: Int) async throws -> MemberLoanPage {
        try await get(path: ["member", "loans"], token: token, page: page)
    }

    func fetchPointsBalance(token: String) async throws -> PointsBalanceResponse {
        try await get(path: ["points", "balance"], token: token)
    }

    func fetchPointsHistory(token: String, page: Int) async throws -> PointHistoryPage {
        try await get(path: ["points", "history"], token: token, page: page)
    }

    func fetchUnifiedTransactions(token: String, page: Int) async throws -> UnifiedTransactionsResponse {
        try await get(path: ["member", "transactions", "unified"], token: token, page: page)
    }

    func fetchStoreCatalog(token: String) async throws -> MemberCatalogResponse {
        try await get(path: ["member", "store", "catalog"], token: token)
    }

    func fetchStoreAccountSummary(token: String) async throws -> MemberStoreAccountResponse {
        try await get(path: ["member", "store-account", "summary"], token: token)
    }

    func fetchCoffeeMenu(token: String) async throws -> MemberCatalogResponse {
        try await get(path: ["member", "coffee", "menu"], token: token)
    }

    func fetchProfile(token: String) async throws -> MemberProfileResponse {
        try await get(path: ["member", "profile"], token: token)
    }

    func fetchNotifications(token: String, page: Int) async throws -> MemberNotificationsResponse {
        try await get(path: ["member", "notifications"], token: token, page: page)
    }

    private func get<T: Decodable>(path: [String], token: String, page: Int? = nil) async throws -> T {
        guard !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw MemberDataError.unauthorized
        }

        var url = environment.memberAPIURL(pathSegments: path)
        if let page {
            guard page > 0 else { throw MemberDataError.invalidResponse }
            url.append(queryItems: [URLQueryItem(name: "page", value: String(page))])
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = timeoutInterval
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await httpClient.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError {
            if urlError.code == .cancelled {
                throw CancellationError()
            }
            if urlError.code == .timedOut {
                throw MemberDataError.timeout
            }
            throw MemberDataError.offline
        } catch {
            throw MemberDataError.unavailable
        }

        try Task.checkCancellation()

        guard let httpResponse = response as? HTTPURLResponse else {
            throw MemberDataError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200...299:
            do {
                return try decoder.decode(T.self, from: data)
            } catch {
                throw MemberDataError.invalidResponse
            }
        case 401:
            throw MemberDataError.unauthorized
        case 403:
            throw MemberDataError.forbidden
        default:
            throw MemberDataError.unavailable
        }
    }
}
