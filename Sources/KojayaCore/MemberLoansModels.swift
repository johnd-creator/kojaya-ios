import Foundation

/// Reference metadata describing a loan product.
struct LoanTypeRef: Decodable, Equatable, Sendable {
    let id: Int?
    let code: String?
    let name: String?
    let description: String?
}

/// Read-only DTO for a single member loan (`GET /api/v1/member/loans`).
struct MemberLoan: Identifiable, Decodable, Equatable, Sendable {
    let id: Int
    let loanTypeID: Int?
    let referenceNo: String?
    let principalAmount: Decimal
    let installmentAmount: Decimal
    let totalAmount: Decimal
    let outstandingAmount: Decimal
    let termMonths: Int
    let firstDueDate: String?
    let status: String
    let approvalStage: String?
    let loanType: LoanTypeRef?

    enum CodingKeys: String, CodingKey {
        case id
        case loanTypeID = "loan_type_id"
        case referenceNo = "reference_no"
        case principalAmount = "principal_amount"
        case installmentAmount = "installment_amount"
        case totalAmount = "total_amount"
        case outstandingAmount = "outstanding_amount"
        case termMonths = "term_months"
        case firstDueDate = "first_due_date"
        case status
        case approvalStage = "approval_stage"
        case loanType = "loan_type"
    }

    init(
        id: Int,
        loanTypeID: Int? = nil,
        referenceNo: String? = nil,
        principalAmount: Decimal,
        installmentAmount: Decimal = 0,
        totalAmount: Decimal = 0,
        outstandingAmount: Decimal = 0,
        termMonths: Int = 0,
        firstDueDate: String? = nil,
        status: String,
        approvalStage: String? = nil,
        loanType: LoanTypeRef? = nil
    ) {
        self.id = id
        self.loanTypeID = loanTypeID
        self.referenceNo = referenceNo
        self.principalAmount = principalAmount
        self.installmentAmount = installmentAmount
        self.totalAmount = totalAmount
        self.outstandingAmount = outstandingAmount
        self.termMonths = termMonths
        self.firstDueDate = firstDueDate
        self.status = status
        self.approvalStage = approvalStage
        self.loanType = loanType
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        loanTypeID = try container.decodeIfPresent(Int.self, forKey: .loanTypeID)
        referenceNo = try container.decodeIfPresent(String.self, forKey: .referenceNo)
        principalAmount = try container.decode(ExactDecimal.self, forKey: .principalAmount).value
        installmentAmount = try container.decodeIfPresent(ExactDecimal.self, forKey: .installmentAmount)?.value ?? 0
        totalAmount = try container.decodeIfPresent(ExactDecimal.self, forKey: .totalAmount)?.value ?? 0
        outstandingAmount = try container.decodeIfPresent(ExactDecimal.self, forKey: .outstandingAmount)?.value ?? 0
        termMonths = try container.decodeIfPresent(Int.self, forKey: .termMonths) ?? 0
        firstDueDate = try container.decodeIfPresent(String.self, forKey: .firstDueDate)
        status = try container.decodeIfPresent(String.self, forKey: .status) ?? "APPLIED"
        approvalStage = try container.decodeIfPresent(String.self, forKey: .approvalStage)
        loanType = try container.decodeIfPresent(LoanTypeRef.self, forKey: .loanType)
    }

    var statusLabel: String {
        switch status.uppercased() {
        case "APPLIED":
            return "Diajukan"
        case "APPROVED":
            return "Disetujui"
        case "DISBURSED", "ACTIVE":
            return "Aktif"
        case "PAID", "CLOSED":
            return "Lunas"
        case "REJECTED":
            return "Ditolak"
        default:
            return status
        }
    }
}

struct MemberLoanPage: Decodable, Equatable, Sendable {
    let data: [MemberLoan]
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
        data: [MemberLoan],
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
        data = try container.decodeIfPresent([MemberLoan].self, forKey: .data) ?? []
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

enum MemberLoansState: Equatable, Sendable {
    case loading
    case empty
    case restricted(String)
    case failed(String)
    case ready(loans: [MemberLoan])
}
