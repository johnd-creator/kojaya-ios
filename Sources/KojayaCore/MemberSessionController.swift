import Combine
import Foundation

/// Coordinates session restoration, permission gating, logout cleanup, and
/// account-switch isolation so stale responses from old accounts are ignored.
///
/// Auto-renewal (`session_protocol: 2`) is intentionally disabled until its
/// contract is verified against QA.
@MainActor
final class MemberSessionController: ObservableObject {
    @Published private(set) var status: SessionStatus = .signedOut
    @Published private(set) var lastLogoutNotice: String?

    private let tokenStore: any TokenStore
    private let sessionService: any SessionService
    private var generation = 0

    private static let knownLifecycleValues: Set<String> = [
        "active",
        "under_review",
        "revision_required",
        "rejected",
        "waiting_verification",
        "blocked"
    ]

    init(tokenStore: any TokenStore, sessionService: any SessionService) {
        self.tokenStore = tokenStore
        self.sessionService = sessionService
    }

    /// Re-verifies any persisted Bearer token on app launch before exposing private data.
    func restoreSession() async {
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

        generation += 1
        let requestGeneration = generation
        lastLogoutNotice = nil
        status = .checking

        do {
            let response = try await sessionService.fetchSession(token: token)
            guard requestGeneration == generation, !Task.isCancelled else {
                return
            }
            let abilities = Set(response.token?.abilities ?? [])
            let snapshot = SessionSnapshot(user: response.user, abilities: abilities)
            if snapshot.canReadMember {
                status = .active(snapshot)
            } else {
                status = .restricted(
                    user: response.user,
                    reason: "Akun ini belum memiliki izin akses anggota."
                )
            }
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
        let snapshot = SessionSnapshot(
            user: user,
            abilities: abilities,
            memberStatus: response.memberStatus,
            validationStatus: response.validationStatus,
            lifecycleExperience: response.lifecycleExperience,
            onboardingNextStep: response.onboardingNextStep
        )

        if let experience = response.lifecycleExperience?.lowercased(),
           !Self.knownLifecycleValues.contains(experience) {
            status = .restricted(
                user: user,
                reason: "Status keanggotaan belum dikenali. Akses dibatasi sementara."
            )
            return
        }

        if response.lifecycleExperience?.lowercased() == "blocked" {
            status = .restricted(
                user: user,
                reason: "Status keanggotaan tidak aktif atau sedang dibatasi."
            )
            return
        }

        if snapshot.canReadMember {
            status = .active(snapshot)
        } else {
            status = .restricted(
                user: user,
                reason: "Akun ini belum memiliki izin akses anggota."
            )
        }
    }

    /// Clears local credentials and state immediately, then attempts best-effort
    /// remote revocation. If the server is unreachable, explains clearly that
    /// remote revocation could not be confirmed.
    @discardableResult
    func logout() async -> LogoutResult {
        let existingToken = try? tokenStore.readToken()
        generation += 1
        try? tokenStore.deleteToken()
        status = .signedOut

        guard let token = existingToken,
              !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            lastLogoutNotice = nil
            return LogoutResult(remoteRevocationConfirmed: true, notice: nil)
        }

        do {
            try await sessionService.logout(token: token)
            lastLogoutNotice = nil
            return LogoutResult(remoteRevocationConfirmed: true, notice: nil)
        } catch {
            let notice = "Keluar di perangkat ini berhasil, tetapi pencabutan sesi di server belum dapat dikonfirmasi."
            lastLogoutNotice = notice
            return LogoutResult(remoteRevocationConfirmed: false, notice: notice)
        }
    }
}
