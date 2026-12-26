import Combine
import Foundation

/// Coordinates session restoration, server-verified member lifecycle gating,
/// logout cleanup, and account-switch isolation.
///
/// Important: `GET /api/auth/session` grants `member:read` to both ACTIVE and
/// onboarding members without returning `member_status`/`validation_status`.
/// On restore, this controller fetches `GET /api/v1/member/dashboard` (onboarding-safe)
/// before unlocking financial navigation.
///
/// Auto-renewal (`session_protocol: 2`) remains disabled until verified against QA.
@MainActor
final class MemberSessionController: ObservableObject {
    @Published private(set) var status: SessionStatus = .signedOut
    @Published private(set) var lastLogoutNotice: String?

    private let tokenStore: any TokenStore
    private let sessionService: any SessionService
    private let memberDataService: (any MemberDataService)?
    private var generation = 0

    init(
        tokenStore: any TokenStore,
        sessionService: any SessionService,
        memberDataService: (any MemberDataService)? = nil
    ) {
        self.tokenStore = tokenStore
        self.sessionService = sessionService
        self.memberDataService = memberDataService
    }

    var currentGeneration: Int { generation }

    func activeToken() -> String? {
        guard case .active = status else { return nil }
        return try? tokenStore.readToken()
    }

    /// Re-verifies persisted Bearer token AND actual member lifecycle status
    /// before exposing private or financial data.
    func restoreSession() async {
        generation += 1
        let requestGeneration = generation
        let token: String?
        do {
            token = try tokenStore.readToken()
        } catch {
            status = .expired(message: "Sesi lokal tidak dapat dibaca. Silakan masuk kembali.")
            return
        }

        guard let token, !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            status = .signedOut
            return
        }

        lastLogoutNotice = nil
        status = .checking

        do {
            let sessionResponse = try await sessionService.fetchSession(token: token)
            guard requestGeneration == generation, !Task.isCancelled else {
                return
            }

            let abilities = Set(sessionResponse.token?.abilities ?? [])
            guard abilities.contains("*") || abilities.contains("member:read") else {
                status = .restricted(
                    user: sessionResponse.user,
                    reason: "Akun ini belum memiliki izin akses anggota."
                )
                return
            }

            guard let memberDataService else {
                status = .restricted(
                    user: sessionResponse.user,
                    reason: "Status keanggotaan belum dapat diverifikasi dari server."
                )
                return
            }

            let dashboard: MemberDashboardResponse
            do {
                dashboard = try await memberDataService.fetchDashboard(token: token)
            } catch is CancellationError {
                return
            } catch MemberDataError.unauthorized {
                guard requestGeneration == generation else { return }
                try? tokenStore.deleteToken()
                status = .expired(message: "Sesi telah berakhir. Silakan masuk kembali.")
                return
            } catch MemberDataError.forbidden {
                guard requestGeneration == generation else { return }
                status = .restricted(
                    user: sessionResponse.user,
                    reason: "Akses keanggotaan Anda sedang dibatasi."
                )
                return
            } catch MemberDataError.offline, MemberDataError.timeout {
                guard requestGeneration == generation else { return }
                status = .offline(
                    message: "Tidak dapat memverifikasi status keanggotaan. Periksa koneksi lalu coba lagi."
                )
                return
            } catch {
                guard requestGeneration == generation else { return }
                status = .restricted(
                    user: sessionResponse.user,
                    reason: "Status keanggotaan belum dapat diverifikasi. Akses dibatasi sementara."
                )
                return
            }

            guard requestGeneration == generation, !Task.isCancelled else {
                return
            }

            let member = dashboard.data.member
            let experience = MemberLifecycleExperience.resolve(
                memberStatus: member?.status,
                validationStatus: member?.validationStatus
            )

            let snapshot = SessionSnapshot(
                user: sessionResponse.user,
                abilities: abilities,
                memberStatus: member?.status,
                validationStatus: member?.validationStatus,
                lifecycleExperience: experience.rawValue,
                onboardingNextStep: experience.defaultOnboardingStep
            )

            if experience == .blockedUnknown {
                status = .restricted(
                    user: sessionResponse.user,
                    reason: "Status keanggotaan tidak aktif atau belum dikenali. Akses keuangan dibatasi."
                )
                return
            }

            status = .active(snapshot)
        } catch is CancellationError {
            return
        } catch SessionServiceError.unauthorized {
            guard requestGeneration == generation else { return }
            try? tokenStore.deleteToken()
            status = .expired(message: "Sesi telah berakhir. Silakan masuk kembali.")
        } catch SessionServiceError.forbidden {
            guard requestGeneration == generation else { return }
            status = .restricted(
                user: nil,
                reason: "Akses keanggotaan Anda sedang dibatasi."
            )
        } catch SessionServiceError.offline, SessionServiceError.timeout {
            guard requestGeneration == generation else { return }
            status = .offline(
                message: "Tidak dapat memverifikasi sesi saat ini. Periksa koneksi lalu coba lagi."
            )
        } catch {
            guard requestGeneration == generation else { return }
            status = .offline(
                message: "Layanan sesi sedang tidak tersedia. Silakan coba lagi."
            )
        }
    }

    /// Transitions immediately after a verified login, invalidating any in-flight
    /// requests that belonged to a previous account.
    func didAuthenticate(with response: LoginResponse) {
        generation += 1
        lastLogoutNotice = nil

        guard let user = response.user else {
            status = .restricted(
                user: nil,
                reason: "Data identitas anggota tidak lengkap. Silakan coba lagi."
            )
            return
        }

        let abilities = Set(response.abilities)
        guard abilities.contains("*") || abilities.contains("member:read") else {
            status = .restricted(
                user: user,
                reason: "Akun ini belum memiliki izin akses anggota."
            )
            return
        }

        let experience = MemberLifecycleExperience.resolve(
            memberStatus: response.memberStatus,
            validationStatus: response.validationStatus,
            explicitExperience: response.lifecycleExperience
        )

        if experience == .blockedUnknown {
            status = .restricted(
                user: user,
                reason: "Status keanggotaan tidak aktif atau belum dikenali. Akses keuangan dibatasi."
            )
            return
        }

        let snapshot = SessionSnapshot(
            user: user,
            abilities: abilities,
            memberStatus: response.memberStatus,
            validationStatus: response.validationStatus,
            lifecycleExperience: experience.rawValue,
            onboardingNextStep: response.onboardingNextStep ?? experience.defaultOnboardingStep
        )
        status = .active(snapshot)
    }

    /// Immediately clears local credentials and marks the session expired (e.g. after 401).
    func expireSession(message: String = "Sesi telah berakhir. Silakan masuk kembali.") {
        generation += 1
        try? tokenStore.deleteToken()
        lastLogoutNotice = nil
        status = .expired(message: message)
    }

    /// Clears local credentials and state immediately, then attempts best-effort
    /// remote revocation. If the server is unreachable, explains clearly that
    /// remote revocation could not be confirmed.
    @discardableResult
    func logout() async -> LogoutResult {
        generation += 1
        let logoutGeneration = generation
        let existingToken = Result { try tokenStore.readToken() }
        var warnings: [String] = []
        do {
            try tokenStore.deleteToken()
        } catch {
            warnings.append("Sesi lokal belum dapat dihapus. Periksa penyimpanan perangkat sebelum membuka kembali aplikasi.")
        }
        lastLogoutNotice = warnings.first
        status = .signedOut

        let confirmed: Bool
        do {
            if let token = try existingToken.get(),
               !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                try await sessionService.logout(token: token)
            }
            confirmed = true
        } catch {
            confirmed = false
            warnings.append("Pencabutan sesi di server belum dapat dikonfirmasi.")
        }
        let notice = warnings.isEmpty ? nil : warnings.joined(separator: " ")
        if generation == logoutGeneration {
            lastLogoutNotice = notice
        }
        return LogoutResult(remoteRevocationConfirmed: confirmed, notice: notice)
    }
}
