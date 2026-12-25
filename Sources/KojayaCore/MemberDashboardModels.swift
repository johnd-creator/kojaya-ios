import Foundation

/// Mirrors `App\Enums\Cooperative\MemberLifecycleExperience` from Laravel.
enum MemberLifecycleExperience: String, Equatable, Sendable {
    case waitingVerification = "WAITING_VERIFICATION"
    case underReview = "UNDER_REVIEW"
    case revisionRequired = "REVISION_REQUIRED"
    case rejected = "REJECTED"
    case active = "ACTIVE"
    case blockedUnknown = "BLOCKED_UNKNOWN"

    var isActive: Bool {
        self == .active
    }

    var isOnboarding: Bool {
        switch self {
        case .waitingVerification, .underReview, .revisionRequired, .rejected:
            return true
        case .active, .blockedUnknown:
            return false
        }
    }

    var defaultOnboardingStep: String {
        switch self {
        case .waitingVerification:
            return "waiting_admin_acceptance"
        case .underReview:
            return "waiting_final_approval"
        case .revisionRequired:
            return "revision_required"
        case .rejected:
            return "rejected"
        case .active:
            return "dashboard"
        case .blockedUnknown:
            return "blocked"
        }
    }

    static func resolve(
        memberStatus: String?,
        validationStatus: String?,
        explicitExperience: String? = nil
    ) -> MemberLifecycleExperience {
        if let explicit = explicitExperience?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(),
           !explicit.isEmpty {
            return MemberLifecycleExperience(rawValue: explicit) ?? .blockedUnknown
        }

        let status = memberStatus?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let validation = validationStatus?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()

        switch (status, validation) {
        case ("PENDING", "PENDING"):
            return .waitingVerification
        case ("PENDING", "PENDING_REVIEW"):
            return .underReview
        case ("INACTIVE", "REVISION"):
            return .revisionRequired
        case ("INACTIVE", "REJECTED"):
            return .rejected
        case ("ACTIVE", "ACTIVE"):
            return .active
        default:
            return .blockedUnknown
        }
    }
}

/// DTO for `GET /api/v1/member/dashboard` `data.summary`.
struct MemberDashboardSummary: Decodable, Equatable, Sendable {
    let savingsBalance: Decimal
    let pendingInvoices: Int
    let activeLoans: Int
    let loanOutstanding: Decimal
    let pointsBalance: Int
    let memberTier: String?
    let unreadNotifications: Int

    enum CodingKeys: String, CodingKey {
        case savingsBalance = "savings_balance"
        case pendingInvoices = "pending_invoices"
        case activeLoans = "active_loans"
        case loanOutstanding = "loan_outstanding"
        case pointsBalance = "points_balance"
        case memberTier = "member_tier"
        case unreadNotifications = "unread_notifications"
    }

    init(
        savingsBalance: Decimal,
        pendingInvoices: Int,
        activeLoans: Int = 0,
        loanOutstanding: Decimal,
        pointsBalance: Int = 0,
        memberTier: String? = nil,
        unreadNotifications: Int
    ) {
        self.savingsBalance = savingsBalance
        self.pendingInvoices = pendingInvoices
        self.activeLoans = activeLoans
        self.loanOutstanding = loanOutstanding
        self.pointsBalance = pointsBalance
        self.memberTier = memberTier
        self.unreadNotifications = unreadNotifications
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        savingsBalance = try container.decodeIfPresent(ExactDecimal.self, forKey: .savingsBalance)?.value ?? 0
        pendingInvoices = try container.decodeIfPresent(Int.self, forKey: .pendingInvoices) ?? 0
        activeLoans = try container.decodeIfPresent(Int.self, forKey: .activeLoans) ?? 0
        loanOutstanding = try container.decodeIfPresent(ExactDecimal.self, forKey: .loanOutstanding)?.value ?? 0
        pointsBalance = try container.decodeIfPresent(Int.self, forKey: .pointsBalance) ?? 0
        memberTier = try container.decodeIfPresent(String.self, forKey: .memberTier)
        unreadNotifications = try container.decodeIfPresent(Int.self, forKey: .unreadNotifications) ?? 0
    }
}

struct MemberDashboardPayload: Decodable, Equatable, Sendable {
    let member: MemberProfileDetails?
    let summary: MemberDashboardSummary?
}

struct MemberDashboardResponse: Decodable, Equatable, Sendable {
    let data: MemberDashboardPayload
}
