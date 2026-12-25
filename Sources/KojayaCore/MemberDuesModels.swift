import Foundation

/// Read-only DTO for a single member dues invoice (`GET /api/v1/member/dues/invoices`).
struct MemberInvoice: Identifiable, Decodable, Equatable, Sendable {
    let id: Int
    let period: String?
    let amount: Decimal
    let paidAmount: Decimal
    /// Remaining amount supplied directly by the backend (never computed on iOS).
    let remainingAmount: Decimal?
    let dueDate: String?
    let status: String
    let contributionType: SavingsContributionType?

    enum CodingKeys: String, CodingKey {
        case id
        case period
        case amount
        case paidAmount = "paid_amount"
        case remainingAmount = "remaining_amount"
        case dueDate = "due_date"
        case status
        case contributionType = "contribution_type"
    }

    init(
        id: Int,
        period: String? = nil,
        amount: Decimal,
        paidAmount: Decimal = 0,
        remainingAmount: Decimal?,
        dueDate: String? = nil,
        status: String,
        contributionType: SavingsContributionType? = nil
    ) {
        self.id = id
        self.period = period
        self.amount = amount
        self.paidAmount = paidAmount
        self.remainingAmount = remainingAmount
        self.dueDate = dueDate
        self.status = status
        self.contributionType = contributionType
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        period = try container.decodeIfPresent(String.self, forKey: .period)
        amount = try container.decode(ExactDecimal.self, forKey: .amount).value
        paidAmount = try container.decodeIfPresent(ExactDecimal.self, forKey: .paidAmount)?.value ?? 0
        remainingAmount = try container.decodeIfPresent(ExactDecimal.self, forKey: .remainingAmount)?.value
        dueDate = try container.decodeIfPresent(String.self, forKey: .dueDate)
        status = try container.decodeIfPresent(String.self, forKey: .status) ?? "UNPAID"
        contributionType = try container.decodeIfPresent(SavingsContributionType.self, forKey: .contributionType)
    }

    var statusLabel: String {
        switch status.uppercased() {
        case "PAID":
            return "Lunas"
        case "PARTIAL":
            return "Sebagian"
        case "UNPAID":
            return "Belum dibayar"
        default:
            return status
        }
    }
}

/// Paginated response supporting both root-level and `meta`-nested Laravel paginators.
struct LaravelPaginationMeta: Decodable, Equatable, Sendable {
    let currentPage: Int
    let lastPage: Int
    let perPage: Int
    let total: Int

    enum CodingKeys: String, CodingKey {
        case currentPage = "current_page"
        case lastPage = "last_page"
        case perPage = "per_page"
        case total
    }
}

struct MemberInvoicePage: Decodable, Equatable, Sendable {
    let data: [MemberInvoice]
    let currentPage: Int
    let lastPage: Int
    let perPage: Int
    let total: Int

    enum CodingKeys: String, CodingKey {
        case data
        case currentPage = "current_page"
        case lastPage = "last_page"
        case perPage = "per_page"
        case total
        case meta
    }

    init(
        data: [MemberInvoice],
        currentPage: Int = 1,
        lastPage: Int = 1,
        perPage: Int = 15,
        total: Int? = nil
    ) {
        self.data = data
        self.currentPage = currentPage
        self.lastPage = lastPage
        self.perPage = perPage
        self.total = total ?? data.count
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        data = try container.decodeIfPresent([MemberInvoice].self, forKey: .data) ?? []
        if let meta = try container.decodeIfPresent(LaravelPaginationMeta.self, forKey: .meta) {
            currentPage = meta.currentPage
            lastPage = meta.lastPage
            perPage = meta.perPage
            total = meta.total
        } else {
            currentPage = try container.decodeIfPresent(Int.self, forKey: .currentPage) ?? 1
            lastPage = try container.decodeIfPresent(Int.self, forKey: .lastPage) ?? 1
            perPage = try container.decodeIfPresent(Int.self, forKey: .perPage) ?? 15
            total = try container.decodeIfPresent(Int.self, forKey: .total) ?? data.count
        }
    }
}

enum MemberDuesState: Equatable, Sendable {
    case loading
    case empty
    case restricted(String)
    case failed(String)
    case ready(invoices: [MemberInvoice])
}
