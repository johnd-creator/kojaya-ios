import Foundation

/// Decodes exact currency amounts from JSON numbers or numeric strings without using `Double`.
struct ExactDecimal: Decodable, Equatable, Sendable {
    let value: Decimal

    init(_ value: Decimal) {
        self.value = value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let decimal = try? container.decode(Decimal.self) {
            self.value = decimal
            return
        }
        if let stringValue = try? container.decode(String.self) {
            let trimmed = stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.range(of: #"^-?[0-9]+(?:\.[0-9]+)?$"#, options: .regularExpression) != nil,
               let decimal = Decimal(string: trimmed, locale: Locale(identifier: "en_US_POSIX")) {
                self.value = decimal
                return
            }
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Cannot parse Decimal from string value."
            )
        }
        throw DecodingError.typeMismatch(
            Decimal.self,
            DecodingError.Context(
                codingPath: container.codingPath,
                debugDescription: "Expected numeric or string representation of Decimal."
            )
        )
    }
}

/// DTO for `GET /api/v1/member/savings/summary` `data` object.
struct SavingsSummary: Decodable, Equatable, Sendable {
    let totalBalance: Decimal
    let totalPaid: Decimal
    let pendingInvoices: Int
    let pendingInvoiceAmount: Decimal

    enum CodingKeys: String, CodingKey {
        case totalBalance = "total_balance"
        case totalPaid = "total_paid"
        case pendingInvoices = "pending_invoices"
        case pendingInvoiceAmount = "pending_invoice_amount"
    }

    init(
        totalBalance: Decimal,
        totalPaid: Decimal,
        pendingInvoices: Int,
        pendingInvoiceAmount: Decimal
    ) {
        self.totalBalance = totalBalance
        self.totalPaid = totalPaid
        self.pendingInvoices = pendingInvoices
        self.pendingInvoiceAmount = pendingInvoiceAmount
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        totalBalance = try container.decode(ExactDecimal.self, forKey: .totalBalance).value
        totalPaid = try container.decode(ExactDecimal.self, forKey: .totalPaid).value
        pendingInvoices = try container.decode(Int.self, forKey: .pendingInvoices)
        pendingInvoiceAmount = try container.decode(ExactDecimal.self, forKey: .pendingInvoiceAmount).value
    }
}

/// Wrapper for `GET /api/v1/member/savings/summary`.
struct SavingsSummaryResponse: Decodable, Equatable, Sendable {
    let data: SavingsSummary
}

/// Contribution type metadata nested inside a savings ledger entry.
struct SavingsContributionType: Decodable, Equatable, Sendable {
    let id: Int
    let code: String
    let name: String
    let category: String?
}

/// Single ledger row returned by `GET /api/v1/member/savings/ledger`.
struct SavingsLedgerEntry: Identifiable, Decodable, Equatable, Sendable {
    let id: Int
    let entryType: String?
    let ledgerScope: String?
    let category: String?
    let contributionType: SavingsContributionType?
    let description: String?
    let postedAt: String?
    let debit: Decimal
    let credit: Decimal
    let balanceDelta: Decimal

    enum CodingKeys: String, CodingKey {
        case id
        case entryType = "entry_type"
        case ledgerScope = "ledger_scope"
        case category
        case contributionType = "contribution_type"
        case description
        case postedAt = "posted_at"
        case debit
        case credit
        case balanceDelta = "balance_delta"
    }

    init(
        id: Int,
        entryType: String? = nil,
        ledgerScope: String? = nil,
        category: String? = nil,
        contributionType: SavingsContributionType? = nil,
        description: String? = nil,
        postedAt: String? = nil,
        debit: Decimal = 0,
        credit: Decimal = 0,
        balanceDelta: Decimal = 0
    ) {
        self.id = id
        self.entryType = entryType
        self.ledgerScope = ledgerScope
        self.category = category
        self.contributionType = contributionType
        self.description = description
        self.postedAt = postedAt
        self.debit = debit
        self.credit = credit
        self.balanceDelta = balanceDelta
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        entryType = try container.decodeIfPresent(String.self, forKey: .entryType)
        ledgerScope = try container.decodeIfPresent(String.self, forKey: .ledgerScope)
        category = try container.decodeIfPresent(String.self, forKey: .category)
        contributionType = try container.decodeIfPresent(SavingsContributionType.self, forKey: .contributionType)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        postedAt = try container.decodeIfPresent(String.self, forKey: .postedAt)
        debit = try container.decode(ExactDecimal.self, forKey: .debit).value
        credit = try container.decode(ExactDecimal.self, forKey: .credit).value
        balanceDelta = try container.decode(ExactDecimal.self, forKey: .balanceDelta).value
    }
}

/// Paginated response for `GET /api/v1/member/savings/ledger`.
struct SavingsLedgerPage: Decodable, Equatable, Sendable {
    let data: [SavingsLedgerEntry]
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
    }

    init(
        data: [SavingsLedgerEntry],
        currentPage: Int = 1,
        lastPage: Int = 1,
        perPage: Int = 20,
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
        data = try container.decodeIfPresent([SavingsLedgerEntry].self, forKey: .data) ?? []
        currentPage = try container.decodeIfPresent(Int.self, forKey: .currentPage) ?? 1
        lastPage = try container.decodeIfPresent(Int.self, forKey: .lastPage) ?? 1
        perPage = try container.decodeIfPresent(Int.self, forKey: .perPage) ?? 20
        total = try container.decodeIfPresent(Int.self, forKey: .total) ?? data.count
    }
}

/// Read-only screen state for `MemberSavingsView`.
enum MemberSavingsState: Equatable, Sendable {
    case loading
    case empty
    case restricted(String)
    case failed(String)
    case ready(summary: SavingsSummary, entries: [SavingsLedgerEntry])
}
