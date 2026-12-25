import Foundation

/// Official Android artwork asset names mapped from `DashboardScreen.kt` and `P01-aset.md`.
enum KojayaArtworkAsset: String, CaseIterable, Sendable {
    case logoFull = "logo_kojaya_full"
    case homeWallet = "home_wallet"
    case homeDues = "home_dues"
    case homeSavings = "home_savings"
    case homeLoan = "home_loan"
    case homePoints = "home_points"
    case homeCoffee = "home_coffee"
    case homeTransactions = "home_transactions"
    case homeStore = "home_store"
    case homeStoreCredit = "home_store_credit"
}

/// Supported member home navigation targets.
enum MemberHomeDestination: String, CaseIterable, Hashable, Sendable {
    case dues
    case savings
    case loans
    case points
    case coffee
    case transactions
    case store
    case storeCredit
    case payments
    case notifications
    case profile
}

/// Single quick action button displayed on the member home screen.
struct HomeQuickAction: Identifiable, Equatable, Sendable {
    let id: MemberHomeDestination
    let title: String
    let asset: KojayaArtworkAsset
    let requiredAbility: String

    static let allActions: [HomeQuickAction] = [
        HomeQuickAction(id: .dues, title: "Bayar Iuran", asset: .homeDues, requiredAbility: "member:read"),
        HomeQuickAction(id: .savings, title: "Simpanan", asset: .homeSavings, requiredAbility: "member:read"),
        HomeQuickAction(id: .loans, title: "Pinjaman", asset: .homeLoan, requiredAbility: "member:read"),
        HomeQuickAction(id: .points, title: "Poin", asset: .homePoints, requiredAbility: "member:read"),
        HomeQuickAction(id: .coffee, title: "Kopi", asset: .homeCoffee, requiredAbility: "member:read"),
        HomeQuickAction(id: .transactions, title: "Transaksi", asset: .homeTransactions, requiredAbility: "member:read"),
        HomeQuickAction(id: .store, title: "Toko", asset: .homeStore, requiredAbility: "member:read"),
        HomeQuickAction(id: .storeCredit, title: "Saldo Toko", asset: .homeStoreCredit, requiredAbility: "member:read")
    ]
}

/// Financial summary displayed on the member home hero card.
///
/// Uses `Decimal` to preserve exact currency precision without `Double` rounding drift.
struct MemberHomeSummary: Equatable, Sendable {
    let memberName: String
    let memberStatusLabel: String
    let savingsBalance: Decimal
    let loanOutstanding: Decimal
    let pendingInvoices: Int
    let unreadNotifications: Int
}

/// High-level screen state for member home.
enum MemberHomeState: Equatable, Sendable {
    case loading
    case empty
    case failed(String)
    case restricted(String)
    case onboarding(step: String)
    case ready(summary: MemberHomeSummary, actions: [HomeQuickAction])
}

/// Routing decision computed from verified session abilities and lifecycle status.
enum MemberHomeRoutingState: Equatable, Sendable {
    case dashboard([HomeQuickAction])
    case onboarding(step: String)
    case restricted(reason: String)
}

/// Pure policy determining whether to show the dashboard, onboarding, or restricted view.
enum MemberHomePolicy {
    static func resolve(
        snapshot: SessionSnapshot,
        availableDestinations: Set<MemberHomeDestination> = Set(MemberHomeDestination.allCases)
    ) -> MemberHomeRoutingState {
        guard snapshot.canReadMember else {
            return .restricted(reason: "Akun ini belum memiliki izin akses anggota.")
        }

        if let experience = snapshot.lifecycleExperience?.lowercased() {
            switch experience {
            case "active":
                break
            case "under_review":
                return .onboarding(step: snapshot.onboardingNextStep ?? "waiting_final_approval")
            case "revision_required":
                return .onboarding(step: snapshot.onboardingNextStep ?? "revision_required")
            case "rejected":
                return .onboarding(step: snapshot.onboardingNextStep ?? "rejected")
            case "waiting_verification":
                return .onboarding(step: snapshot.onboardingNextStep ?? "waiting_admin_acceptance")
            case "blocked":
                return .restricted(reason: "Status keanggotaan tidak aktif atau sedang dibatasi.")
            default:
                return .restricted(reason: "Status keanggotaan belum dikenali. Akses dibatasi sementara.")
            }
        }

        let allowedActions = HomeQuickAction.allActions.filter { action in
            snapshot.hasAbility(action.requiredAbility) && availableDestinations.contains(action.id)
        }
        return .dashboard(allowedActions)
    }

    static func onboardingTitle(for step: String) -> String {
        switch step {
        case "waiting_final_approval":
            return "Menunggu persetujuan akhir admin koperasi."
        case "revision_required":
            return "Data pendaftaran perlu diperbaiki sebelum diaktifkan."
        case "rejected":
            return "Pengajuan keanggotaan ditolak. Hubungi pengurus koperasi."
        case "waiting_admin_acceptance":
            return "Menunggu verifikasi awal dari admin koperasi."
        default:
            return "Proses aktivasi keanggotaan belum selesai."
        }
    }
}

/// Formats Rupiah amounts from exact `Decimal` values.
enum RupiahFormatter {
    static func format(_ amount: Decimal) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = Locale(identifier: "id_ID")
        formatter.currencyCode = "IDR"
        formatter.currencySymbol = "Rp"
        formatter.maximumFractionDigits = 0
        formatter.minimumFractionDigits = 0
        return formatter.string(from: amount as NSDecimalNumber) ?? "Rp\(amount)"
    }
}
