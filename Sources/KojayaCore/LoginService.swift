import Foundation

/// Safe, user-facing failure categories for member login.
enum LoginServiceError: Error, Equatable, Sendable {
    case invalidCredentials
    case forbidden
    case rateLimited
    case timeout
    case invalidResponse
    case tokenStorageFailed
    case unavailable

    var userMessage: String {
        switch self {
        case .invalidCredentials:
            return "Email atau kata sandi tidak sesuai. Periksa kembali lalu coba lagi."
        case .forbidden:
            return "Akses keanggotaan belum aktif atau sedang dibatasi."
        case .rateLimited:
            return "Terlalu banyak percobaan masuk. Tunggu sebentar lalu coba lagi."
        case .timeout:
            return "Permintaan terlalu lama. Periksa koneksi lalu coba lagi."
        case .invalidResponse:
            return "Respons server belum dapat dibaca. Silakan coba lagi."
        case .tokenStorageFailed:
            return "Sesi tidak dapat disimpan dengan aman di perangkat ini. Silakan coba lagi."
        case .unavailable:
            return "Layanan sedang tidak tersedia. Silakan coba lagi."
        }
    }
}

/// Abstraction over member authentication so UI tests and demos stay offline.
protocol LoginService: Sendable {
    func login(_ request: MemberLogin) async throws -> LoginResponse
}

/// Offline simulation scenarios for verifying UI states without network access.
enum SimulatedLoginScenario: String, CaseIterable, Identifiable, Sendable {
    case success
    case invalidCredentials
    case timeout

    var id: String { rawValue }

    var title: String {
        switch self {
        case .success:
            return "Berhasil"
        case .invalidCredentials:
            return "Kredensial ditolak"
        case .timeout:
            return "Timeout"
        }
    }
}

/// Default offline login service returning synthetic fixtures only.
struct SimulatedLoginService: LoginService {
    var scenario: SimulatedLoginScenario
    var delayNanoseconds: UInt64
    var abilities: [String]
    var memberStatus: String?
    var lifecycleExperience: String?
    var tokenStore: (any TokenStore)?

    init(
        scenario: SimulatedLoginScenario = .success,
        delayNanoseconds: UInt64 = 350_000_000,
        abilities: [String] = [],
        memberStatus: String? = nil,
        lifecycleExperience: String? = nil,
        tokenStore: (any TokenStore)? = nil
    ) {
        self.scenario = scenario
        self.delayNanoseconds = delayNanoseconds
        self.abilities = abilities
        self.memberStatus = memberStatus
        self.lifecycleExperience = lifecycleExperience
        self.tokenStore = tokenStore
    }

    func login(_ request: MemberLogin) async throws -> LoginResponse {
        if delayNanoseconds > 0 {
            try await Task.sleep(nanoseconds: delayNanoseconds)
        }
        try Task.checkCancellation()

        switch scenario {
        case .success:
            let response = try LoginResponse(
                tokenType: "Bearer",
                token: "fixture-only",
                abilities: abilities,
                authResult: "simulated_demo",
                user: SessionUser(
                    id: 1,
                    name: "Anggota Demo",
                    email: request.email
                ),
                memberStatus: memberStatus,
                lifecycleExperience: lifecycleExperience
            )
            if let tokenStore {
                do {
                    try tokenStore.saveToken(response.token)
                } catch {
                    throw LoginServiceError.tokenStorageFailed
                }
            }
            return response
        case .invalidCredentials:
            throw LoginServiceError.invalidCredentials
        case .timeout:
            throw LoginServiceError.timeout
        }
    }
}
