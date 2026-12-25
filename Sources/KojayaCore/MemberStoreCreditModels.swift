import Foundation

/// Read-only DTO matching `MemberStoreAccountResource` (`GET /api/v1/member/store-account/summary`).
struct MemberStoreAccount: Decodable, Equatable, Sendable {
    let id: Int
    let balance: Decimal
    let creditLimit: Decimal
    let availableCredit: Decimal
    let availableSpending: Decimal
    let balanceLabel: String
    let status: String
    let statusLabel: String
    let isNegative: Bool
    let openedAt: String?
    let suspendedAt: String?

    enum CodingKeys: String, CodingKey {
        case id
        case balance
        case creditLimit = "credit_limit"
        case availableCredit = "available_credit"
        case availableSpending = "available_spending"
        case balanceLabel = "balance_label"
        case status
        case statusLabel = "status_label"
        case isNegative = "is_negative"
        case openedAt = "opened_at"
        case suspendedAt = "suspended_at"
    }

    init(
        id: Int,
        balance: Decimal,
        creditLimit: Decimal,
        availableCredit: Decimal,
        availableSpending: Decimal? = nil,
        balanceLabel: String,
        status: String,
        statusLabel: String,
        isNegative: Bool? = nil,
        openedAt: String? = nil,
        suspendedAt: String? = nil
    ) {
        self.id = id
        self.balance = balance
        self.creditLimit = creditLimit
        self.availableCredit = availableCredit
        self.availableSpending = availableSpending ?? availableCredit
        self.balanceLabel = balanceLabel
        self.status = status
        self.statusLabel = statusLabel
        self.isNegative = isNegative ?? (balance < 0)
        self.openedAt = openedAt
        self.suspendedAt = suspendedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        balance = try container.decode(ExactDecimal.self, forKey: .balance).value
        creditLimit = try container.decodeIfPresent(ExactDecimal.self, forKey: .creditLimit)?.value ?? 0
        availableCredit = try container.decodeIfPresent(ExactDecimal.self, forKey: .availableCredit)?.value ?? 0
        availableSpending = try container.decodeIfPresent(ExactDecimal.self, forKey: .availableSpending)?.value ?? availableCredit
        balanceLabel = try container.decodeIfPresent(String.self, forKey: .balanceLabel)
            ?? (balance < 0 ? "Pemakaian/utang toko" : "Saldo tersimpan")
        status = try container.decodeIfPresent(String.self, forKey: .status) ?? ""
        statusLabel = try container.decodeIfPresent(String.self, forKey: .statusLabel) ?? status
        isNegative = try container.decodeIfPresent(Bool.self, forKey: .isNegative) ?? (balance < 0)
        openedAt = try container.decodeIfPresent(String.self, forKey: .openedAt)
        suspendedAt = try container.decodeIfPresent(String.self, forKey: .suspendedAt)
    }
}

struct MemberStoreAccountResponse: Decodable, Equatable, Sendable {
    let data: MemberStoreAccount
}

enum MemberStoreCreditState: Equatable, Sendable {
    case loading
    case empty
    case restricted(String)
    case failed(String)
    case ready(account: MemberStoreAccount)
}
