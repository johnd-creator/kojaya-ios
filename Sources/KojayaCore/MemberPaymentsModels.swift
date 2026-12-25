import Foundation

/// Read-only DTO matching `MemberPaymentResource` (`GET /api/v1/member/payments`).
struct MemberPaymentRecord: Identifiable, Decodable, Equatable, Sendable {
    let id: Int
    let invoiceID: Int?
    let amount: Decimal
    let paymentMethod: String?
    let paidAt: String?
    let status: String
    let referenceNo: String?
    let receiptNo: String?
    let hasProof: Bool
    let hasReceipt: Bool
    let notes: String?

    enum CodingKeys: String, CodingKey {
        case id
        case invoiceID = "invoice_id"
        case amount
        case paymentMethod = "payment_method"
        case paidAt = "paid_at"
        case status
        case referenceNo = "reference_no"
        case receiptNo = "receipt_no"
        case hasProof = "has_proof"
        case hasReceipt = "has_receipt"
        case notes
    }

    init(
        id: Int,
        invoiceID: Int? = nil,
        amount: Decimal,
        paymentMethod: String? = nil,
        paidAt: String? = nil,
        status: String,
        referenceNo: String? = nil,
        receiptNo: String? = nil,
        hasProof: Bool = false,
        hasReceipt: Bool = false,
        notes: String? = nil
    ) {
        self.id = id
        self.invoiceID = invoiceID
        self.amount = amount
        self.paymentMethod = paymentMethod
        self.paidAt = paidAt
        self.status = status
        self.referenceNo = referenceNo
        self.receiptNo = receiptNo
        self.hasProof = hasProof
        self.hasReceipt = hasReceipt
        self.notes = notes
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        invoiceID = try container.decodeIfPresent(Int.self, forKey: .invoiceID)
        amount = try container.decode(ExactDecimal.self, forKey: .amount).value
        paymentMethod = try container.decodeIfPresent(String.self, forKey: .paymentMethod)
        paidAt = try container.decodeIfPresent(String.self, forKey: .paidAt)
        status = try container.decodeIfPresent(String.self, forKey: .status) ?? "PENDING"
        referenceNo = try container.decodeIfPresent(String.self, forKey: .referenceNo)
        receiptNo = try container.decodeIfPresent(String.self, forKey: .receiptNo)
        hasProof = try container.decodeIfPresent(Bool.self, forKey: .hasProof) ?? false
        hasReceipt = try container.decodeIfPresent(Bool.self, forKey: .hasReceipt) ?? false
        notes = try container.decodeIfPresent(String.self, forKey: .notes)
    }

    var statusLabel: String {
        switch status.uppercased() {
        case "APPROVED", "PAID":
            return "Disetujui"
        case "PENDING":
            return "Menunggu"
        case "REJECTED", "FAILED":
            return "Ditolak"
        default:
            return status
        }
    }
}

struct MemberPaymentPage: Decodable, Equatable, Sendable {
    let data: [MemberPaymentRecord]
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
        data: [MemberPaymentRecord],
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
        data = try container.decodeIfPresent([MemberPaymentRecord].self, forKey: .data) ?? []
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

enum MemberPaymentsState: Equatable, Sendable {
    case loading
    case empty
    case restricted(String)
    case failed(String)
    case ready(payments: [MemberPaymentRecord])
}
