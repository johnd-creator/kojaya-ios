import Foundation

/// Network boundary for verifying an existing session and logging out.
protocol SessionService: Sendable {
    func fetchSession(token: String) async throws -> SessionResponse
    func logout(token: String) async throws
}

/// URLSession-backed adaptor for `GET /api/auth/session` and `POST /api/auth/logout`.
///
/// - Never logs Authorization headers or Bearer tokens.
/// - Never retries automatically.
final class URLSessionSessionService: SessionService, @unchecked Sendable {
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

    func fetchSession(token: String) async throws -> SessionResponse {
        var request = URLRequest(url: environment.sessionURL)
        request.httpMethod = "GET"
        request.timeoutInterval = timeoutInterval
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, statusCode) = try await perform(request)
        switch statusCode {
        case 200...299:
            do {
                return try decoder.decode(SessionResponse.self, from: data)
            } catch {
                throw SessionServiceError.invalidResponse
            }
        case 401:
            throw SessionServiceError.unauthorized
        case 403:
            throw SessionServiceError.forbidden
        default:
            throw SessionServiceError.unavailable
        }
    }

    func logout(token: String) async throws {
        var request = URLRequest(url: environment.logoutURL)
        request.httpMethod = "POST"
        request.timeoutInterval = timeoutInterval
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (_, statusCode) = try await perform(request)
        switch statusCode {
        case 200...299, 401:
            return
        case 403:
            throw SessionServiceError.forbidden
        default:
            throw SessionServiceError.unavailable
        }
    }

    private func perform(_ request: URLRequest) async throws -> (Data, Int) {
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
                throw SessionServiceError.timeout
            }
            throw SessionServiceError.offline
        } catch {
            throw SessionServiceError.unavailable
        }

        try Task.checkCancellation()

        guard let httpResponse = response as? HTTPURLResponse else {
            throw SessionServiceError.invalidResponse
        }

        return (data, httpResponse.statusCode)
    }
}
