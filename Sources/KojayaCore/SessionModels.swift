import Foundation

/// Token metadata object returned by `GET /api/auth/session`.
///
/// Distinct from the Bearer string `token` returned by `POST /api/auth/login`.
struct SessionTokenMetadata: Decodable, Equatable, Sendable {
    let name: String?
    let abilities: [String]
    let tokenApp: String?
    let tokenVersion: Int?

    enum CodingKeys: String, CodingKey {
        case name
        case abilities
        case tokenApp = "token_app"
        case tokenVersion = "token_version"
    }

    init(
        name: String? = nil,
        abilities: [String] = [],
        tokenApp: String? = nil,
        tokenVersion: Int? = nil
    ) {
        self.name = name
        self.abilities = abilities
        self.tokenApp = tokenApp
        self.tokenVersion = tokenVersion
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decodeIfPresent(String.self, forKey: .name)
        abilities = try container.decodeIfPresent([String].self, forKey: .abilities) ?? []
        tokenApp = try container.decodeIfPresent(String.self, forKey: .tokenApp)
        tokenVersion = try container.decodeIfPresent(Int.self, forKey: .tokenVersion)
    }
}

/// DTO for `GET /api/auth/session`.
struct SessionResponse: Decodable, Equatable, Sendable {
    let user: SessionUser
    let token: SessionTokenMetadata?

    init(user: SessionUser, token: SessionTokenMetadata? = nil) {
        self.user = user
        self.token = token
    }
}

/// Verified in-memory identity snapshot exposed only after session verification.
struct SessionSnapshot: Equatable, Sendable {
    let user: SessionUser
    let abilities: Set<String>
    let memberStatus: String?
    let validationStatus: String?
    let lifecycleExperience: String?
    let onboardingNextStep: String?

    init(
        user: SessionUser,
        abilities: Set<String>,
        memberStatus: String? = nil,
        validationStatus: String? = nil,
        lifecycleExperience: String? = nil,
        onboardingNextStep: String? = nil
    ) {
        self.user = user
        self.abilities = abilities
        self.memberStatus = memberStatus
        self.validationStatus = validationStatus
        self.lifecycleExperience = lifecycleExperience
        self.onboardingNextStep = onboardingNextStep
    }

    func hasAbility(_ ability: String) -> Bool {
        abilities.contains("*") || abilities.contains(ability)
    }

    var canReadMember: Bool {
        hasAbility("member:read")
    }
}

/// Explicit app-level session states ensuring private data stays hidden until verified.
enum SessionStatus: Equatable, Sendable {
    case signedOut
    case checking
    case active(SessionSnapshot)
    case restricted(user: SessionUser?, reason: String)
    case expired(message: String)
    case offline(message: String)
}

/// Outcome returned after a logout attempt.
struct LogoutResult: Equatable, Sendable {
    let remoteRevocationConfirmed: Bool
    let notice: String?
}

/// Errors produced when verifying or terminating a session.
enum SessionServiceError: Error, Equatable, Sendable {
    case unauthorized
    case forbidden
    case offline
    case timeout
    case invalidResponse
    case unavailable
}
