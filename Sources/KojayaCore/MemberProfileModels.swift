import Foundation

/// Organization reference nested in a member profile.
struct MemberOrganization: Decodable, Equatable, Sendable {
    let id: String?
    let name: String?
}

/// Read-only DTO matching `MemberResourceDto` (`GET /api/v1/member/profile`).
struct MemberProfileDetails: Decodable, Equatable, Sendable {
    let id: Int
    let memberNo: String?
    let name: String?
    let email: String?
    let phone: String?
    let address: String?
    let status: String?
    let validationStatus: String?
    let joinedAt: String?
    let membershipTypeLabel: String?
    let bankName: String?
    let bankAccountNumber: String?
    let organization: MemberOrganization?

    enum CodingKeys: String, CodingKey {
        case id
        case memberNo = "member_no"
        case name
        case email
        case phone
        case address
        case status
        case validationStatus = "validation_status"
        case joinedAt = "joined_at"
        case membershipTypeLabel = "jenis_anggota_label"
        case bankName = "bank_name"
        case bankAccountNumber = "bank_account_number"
        case organization
    }

    /// Returns a masked bank account number keeping only the last 4 characters visible.
    var maskedBankAccountNumber: String? {
        guard let raw = bankAccountNumber?.trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty else {
            return nil
        }
        if raw.count <= 4 {
            return String(repeating: "•", count: raw.count)
        }
        return String(repeating: "•", count: raw.count - 4) + raw.suffix(4)
    }
}

struct MemberProfileBundle: Decodable, Equatable, Sendable {
    let user: SessionUser?
    let member: MemberProfileDetails?
}

struct MemberProfileResponse: Decodable, Equatable, Sendable {
    let data: MemberProfileBundle
}

enum MemberProfileState: Equatable, Sendable {
    case loading
    case empty
    case restricted(String)
    case failed(String)
    case ready(bundle: MemberProfileBundle)
}

/// Read-only notification item (`GET /api/v1/member/notifications`).
struct MemberNotificationItem: Identifiable, Decodable, Equatable, Sendable {
    let id: String
    let title: String
    let message: String?
    let createdAt: String?
    let readAt: String?

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case message
        case body
        case createdAt = "created_at"
        case readAt = "read_at"
    }

    init(
        id: String,
        title: String,
        message: String? = nil,
        createdAt: String? = nil,
        readAt: String? = nil
    ) {
        self.id = id
        self.title = title
        self.message = message
        self.createdAt = createdAt
        self.readAt = readAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let stringID = try? container.decode(String.self, forKey: .id) {
            id = stringID
        } else {
            id = String(try container.decode(Int.self, forKey: .id))
        }
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? "Notifikasi"
        if let msg = try container.decodeIfPresent(String.self, forKey: .message) {
            message = msg
        } else {
            message = try container.decodeIfPresent(String.self, forKey: .body)
        }
        createdAt = try container.decodeIfPresent(String.self, forKey: .createdAt)
        readAt = try container.decodeIfPresent(String.self, forKey: .readAt)
    }

    var isUnread: Bool {
        readAt == nil
    }
}

enum MemberNotificationsState: Equatable, Sendable {
    case loading
    case empty
    case restricted(String)
    case failed(String)
    case ready(items: [MemberNotificationItem])
}
