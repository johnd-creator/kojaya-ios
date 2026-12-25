import Foundation

/// Read-only DTO for `GET /api/v1/points/balance` `data`.
struct PointsBalance: Decodable, Equatable, Sendable {
    let totalPoints: Int
    let pointsEarned: Int
    let pointsRedeemed: Int
    let memberTier: String?
    let nextTier: String?
    let pointsToNextTier: Int

    enum CodingKeys: String, CodingKey {
        case totalPoints = "total_points"
        case pointsEarned = "points_earned"
        case pointsRedeemed = "points_redeemed"
        case memberTier = "member_tier"
        case nextTier = "next_tier"
        case pointsToNextTier = "points_to_next_tier"
    }

    init(
        totalPoints: Int,
        pointsEarned: Int = 0,
        pointsRedeemed: Int = 0,
        memberTier: String? = nil,
        nextTier: String? = nil,
        pointsToNextTier: Int = 0
    ) {
        self.totalPoints = totalPoints
        self.pointsEarned = pointsEarned
        self.pointsRedeemed = pointsRedeemed
        self.memberTier = memberTier
        self.nextTier = nextTier
        self.pointsToNextTier = pointsToNextTier
    }
}

struct PointsBalanceResponse: Decodable, Equatable, Sendable {
    let success: Bool?
    let data: PointsBalance
}

/// Single point mutation row from `GET /api/v1/points/history`.
struct PointTransaction: Identifiable, Decodable, Equatable, Sendable {
    let id: String
    let transactionDate: String?
    let transactionType: String
    let points: Int
    let balanceBefore: Int
    let balanceAfter: Int
    let description: String?
    let referenceNumber: String?

    enum CodingKeys: String, CodingKey {
        case id
        case transactionDate = "transaction_date"
        case transactionType = "transaction_type"
        case points
        case balanceBefore = "balance_before"
        case balanceAfter = "balance_after"
        case description
        case referenceNumber = "reference_number"
    }

    init(
        id: String,
        transactionDate: String? = nil,
        transactionType: String,
        points: Int,
        balanceBefore: Int = 0,
        balanceAfter: Int = 0,
        description: String? = nil,
        referenceNumber: String? = nil
    ) {
        self.id = id
        self.transactionDate = transactionDate
        self.transactionType = transactionType
        self.points = points
        self.balanceBefore = balanceBefore
        self.balanceAfter = balanceAfter
        self.description = description
        self.referenceNumber = referenceNumber
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let stringID = try? container.decode(String.self, forKey: .id) {
            id = stringID
        } else {
            id = String(try container.decode(Int.self, forKey: .id))
        }
        transactionDate = try container.decodeIfPresent(String.self, forKey: .transactionDate)
        transactionType = try container.decodeIfPresent(String.self, forKey: .transactionType) ?? "EARNED"
        points = try container.decodeIfPresent(Int.self, forKey: .points) ?? 0
        balanceBefore = try container.decodeIfPresent(Int.self, forKey: .balanceBefore) ?? 0
        balanceAfter = try container.decodeIfPresent(Int.self, forKey: .balanceAfter) ?? 0
        description = try container.decodeIfPresent(String.self, forKey: .description)
        referenceNumber = try container.decodeIfPresent(String.self, forKey: .referenceNumber)
    }

    var isCredit: Bool {
        points >= 0 && transactionType.uppercased() != "REDEEMED"
    }
}

struct PointHistoryPage: Decodable, Equatable, Sendable {
    let data: [PointTransaction]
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
        data: [PointTransaction],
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
        data = try container.decodeIfPresent([PointTransaction].self, forKey: .data) ?? []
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

enum MemberPointsState: Equatable, Sendable {
    case loading
    case empty
    case restricted(String)
    case failed(String)
    case ready(balance: PointsBalance, history: [PointTransaction])
}
