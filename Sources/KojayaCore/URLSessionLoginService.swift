import Foundation

/// Minimal async HTTP transport abstraction so network adaptors are testable offline.
protocol HTTPClient: Sendable {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

extension URLSession: HTTPClient {}

/// URLSession-backed adaptor for `POST /api/auth/login` against an allowlisted QA host.
///
/// - Never logs request bodies, passwords, headers, or Bearer tokens.
/// - Never retries automatically after timeout or failure.
/// - Never reports success until the Bearer token has been persisted securely.
final class URLSessionLoginService: LoginService, @unchecked Sendable {
    private let environment: QAEnvironment
    private let httpClient: any HTTPClient
    private let tokenStore: any TokenStore
    private let timeoutInterval: TimeInterval
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(
        environment: QAEnvironment,
        httpClient: any HTTPClient = URLSession.shared,
        tokenStore: any TokenStore,
        timeoutInterval: TimeInterval = 15
    ) {
        self.environment = environment
        self.httpClient = httpClient
        self.tokenStore = tokenStore
        self.timeoutInterval = timeoutInterval
    }

    func login(_ request: MemberLogin) async throws -> LoginResponse {
        var urlRequest = URLRequest(url: environment.loginURL)
        urlRequest.httpMethod = "POST"
        urlRequest.timeoutInterval = timeoutInterval
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = try encoder.encode(request)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await httpClient.data(for: urlRequest)
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError {
            if urlError.code == .cancelled {
                throw CancellationError()
            }
            if urlError.code == .timedOut {
                throw LoginServiceError.timeout
            }
            throw LoginServiceError.unavailable
        } catch {
            throw LoginServiceError.unavailable
        }

        try Task.checkCancellation()

        guard let httpResponse = response as? HTTPURLResponse else {
            throw LoginServiceError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200...299:
            let loginResponse: LoginResponse
            do {
                loginResponse = try decoder.decode(LoginResponse.self, from: data)
            } catch {
                throw LoginServiceError.invalidResponse
            }

            do {
                try tokenStore.saveToken(loginResponse.token)
            } catch {
                throw LoginServiceError.tokenStorageFailed
            }

            return loginResponse
        case 403:
            throw LoginServiceError.forbidden
        case 422:
            throw LoginServiceError.invalidCredentials
        case 429:
            throw LoginServiceError.rateLimited
        case 500...599:
            throw LoginServiceError.unavailable
        default:
            throw LoginServiceError.unavailable
        }
    }
}
