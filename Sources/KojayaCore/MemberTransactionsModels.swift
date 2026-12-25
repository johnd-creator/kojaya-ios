import Foundation

/// Read-only DTO for a unified transaction row (`GET /api/v1/member/transactions/unified`).
struct UnifiedTransaction: Identifiable, Decodable, Equatable, Sendable {
    let id: String
    let source: String
    let title: String
    let subtitle: String?
    let amount: Decimal
    let date: String?
    let status: String
    let isPOS: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case source
        case title
        case subtitle
        case amount
        case date
        case status
        case isPOS = "is_pos"
    }

    init(
        id: String,
        source: String,
        title: String,
        subtitle: String? = nil,
        amount: Decimal,
        date: String? = nil,
        status: String,
        isPOS: Bool = false
    ) {
        self.id = id
        self.source = source
        self.title = title
        self.subtitle = subtitle
        self.amount = amount
        self.date = date
        self.status = status
        self.isPOS = isPOS
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let stringID = try? container.decode(String.self, forKey: .id) {
            id = stringID
        } else {
            id = String(try container.decode(Int.self, forKey: .id))
        }
        source = try container.decodeIfPresent(String.self, forKey: .source) ?? ""
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? "Transaksi"
        subtitle = try container.decodeIfPresent(String.self, forKey: .subtitle)
        amount = try container.decode(ExactDecimal.self, forKey: .amount).value
        date = try container.decodeIfPresent(String.self, forKey: .date)
        status = try container.decodeIfPresent(String.self, forKey: .status) ?? ""
        isPOS = try container.decodeIfPresent(Bool.self, forKey: .isPOS) ?? false
    }
}

struct UnifiedTransactionsSummary: Decodable, Equatable, Sendable {
    let totalCount: Int
    let posCount: Int
    let paymentCount: Int
    let totalAmount: Decimal

    enum CodingKeys: String, CodingKey {
        case totalCount = "total_count"
        case posCount = "pos_count"
        case paymentCount = "payment_count"
        case totalAmount = "total_amount"
    }

    init(totalCount: Int, posCount: Int = 0, paymentCount: Int = 0, totalAmount: Decimal) {
        self.totalCount = totalCount
        self.posCount = posCount
        self.paymentCount = paymentCount
        self.totalAmount = totalAmount
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        totalCount = try container.decodeIfPresent(Int.self, forKey: .totalCount) ?? 0
        posCount = try container.decodeIfPresent(Int.self, forKey: .posCount) ?? 0
        paymentCount = try container.decodeIfPresent(Int.self, forKey: .paymentCount) ?? 0
        totalAmount = try container.decodeIfPresent(ExactDecimal.self, forKey: .totalAmount)?.value ?? 0
    }
}

struct UnifiedTransactionsResponse: Decodable, Equatable, Sendable {
    let data: [UnifiedTransaction]
    let summary: UnifiedTransactionsSummary?
    let meta: LaravelPaginationMeta?

    init(
        data: [UnifiedTransaction],
        summary: UnifiedTransactionsSummary? = nil,
        meta: LaravelPaginationMeta? = nil
    ) {
        self.data = data
        self.summary = summary
        self.meta = meta
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        data = try container.decodeIfPresent([UnifiedTransaction].self, forKey: .data) ?? []
        summary = try container.decodeIfPresent(UnifiedTransactionsSummary.self, forKey: .summary)
        meta = try container.decodeIfPresent(LaravelPaginationMeta.self, forKey: .meta)
    }

    enum CodingKeys: String, CodingKey {
        case data
        case summary
        case meta
    }
}

enum MemberTransactionsState: Equatable, Sendable {
    case loading
    case empty
    case restricted(String)
    case failed(String)
    case ready(summary: UnifiedTransactionsSummary?, transactions: [UnifiedTransaction])
}
