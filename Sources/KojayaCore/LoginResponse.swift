import Foundation

/// Validation errors raised when a login JSON payload cannot safely establish a session.
enum LoginResponseError: Error, Equatable {
    case emptyToken
}

/// Authenticated user summary returned by `POST /api/auth/login` and `GET /api/auth/session`.
struct SessionUser: Decodable, Equatable, Sendable {
    let id: Int
    let name: String
    let email: String
    let roles: [String]
    let employeeID: Int?
    let cooperativeMemberID: Int?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case email
        case roles
        case employeeID = "employee_id"
        case cooperativeMemberID = "cooperative_member_id"
    }

    init(
        id: Int,
        name: String,
        email: String,
        roles: [String] = [],
        employeeID: Int? = nil,
        cooperativeMemberID: Int? = nil
    ) {
        self.id = id
        self.name = name
        self.email = email
        self.roles = roles
        self.employeeID = employeeID
        self.cooperativeMemberID = cooperativeMemberID
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        email = try container.decode(String.self, forKey: .email)
        roles = try container.decodeIfPresent([String].self, forKey: .roles) ?? []
        employeeID = try container.decodeIfPresent(Int.self, forKey: .employeeID)
        cooperativeMemberID = try container.decodeIfPresent(Int.self, forKey: .cooperativeMemberID)
    }
}

/// Minimal DTO for `POST /api/auth/login`.
///
/// Matches the Laravel `AuthController::login` contract:
/// - `token` is a required, non-empty Bearer string. An object `token` (such as
///   the shape returned by `GET /api/auth/session`) fails decoding.
/// - `session` is intentionally not required because the backend omits it when
///   `session_protocol` 2 is not used.
/// - Unknown extra keys are ignored for forward compatibility.
struct LoginResponse: Decodable, Equatable, Sendable {
    let tokenType: String?
    let token: String
    let abilities: [String]
    let authResult: String?
    let user: SessionUser?
    let memberStatus: String?
    let validationStatus: String?
    let lifecycleExperience: String?
    let onboardingNextStep: String?

    enum CodingKeys: String, CodingKey {
        case tokenType = "token_type"
        case token
        case abilities
        case authResult = "auth_result"
        case user
        case memberStatus = "member_status"
        case validationStatus = "validation_status"
        case lifecycleExperience = "lifecycle_experience"
        case onboardingNextStep = "onboarding_next_step"
    }

    init(
        tokenType: String? = "Bearer",
        token: String,
        abilities: [String] = [],
        authResult: String? = nil,
        user: SessionUser? = nil,
        memberStatus: String? = nil,
        validationStatus: String? = nil,
        lifecycleExperience: String? = nil,
        onboardingNextStep: String? = nil
    ) throws {
        guard !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw LoginResponseError.emptyToken
        }
        self.tokenType = tokenType
        self.token = token
        self.abilities = abilities
        self.authResult = authResult
        self.user = user
        self.memberStatus = memberStatus
        self.validationStatus = validationStatus
        self.lifecycleExperience = lifecycleExperience
        self.onboardingNextStep = onboardingNextStep
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedToken = try container.decode(String.self, forKey: .token)
        guard !decodedToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw LoginResponseError.emptyToken
        }

        tokenType = try container.decodeIfPresent(String.self, forKey: .tokenType)
        token = decodedToken
        abilities = try container.decodeIfPresent([String].self, forKey: .abilities) ?? []
        authResult = try container.decodeIfPresent(String.self, forKey: .authResult)
        user = try container.decodeIfPresent(SessionUser.self, forKey: .user)
        memberStatus = try container.decodeIfPresent(String.self, forKey: .memberStatus)
        validationStatus = try container.decodeIfPresent(String.self, forKey: .validationStatus)
        lifecycleExperience = try container.decodeIfPresent(String.self, forKey: .lifecycleExperience)
        onboardingNextStep = try container.decodeIfPresent(String.self, forKey: .onboardingNextStep)
    }
}
