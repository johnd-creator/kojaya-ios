import XCTest
@testable import KojayaCore

final class MemberProfileAndNotificationsTests: XCTestCase {
    private let decoder = JSONDecoder()

    func testDecodeProfileAndMaskBankAccountNumber() throws {
        let json = """
        {
          "data": {
            "user": {"id": 1, "name": "Anggota Demo", "email": "demo@example.org", "roles": ["member"]},
            "member": {
              "id": 10,
              "member_no": "KJ-DEMO-001",
              "name": "Anggota Demo",
              "email": "demo@example.org",
              "status": "ACTIVE",
              "validation_status": "APPROVED",
              "joined_at": "2025-01-10",
              "jenis_anggota_label": "Anggota Biasa",
              "bank_name": "Bank Contoh",
              "bank_account_number": "1234567890",
              "organization": {"id": "org-1", "name": "Koperasi Jaya Bersama"}
            }
          }
        }
        """

        let response = try decoder.decode(MemberProfileResponse.self, from: Data(json.utf8))
        XCTAssertEqual(response.data.member?.memberNo, "KJ-DEMO-001")
        XCTAssertEqual(response.data.member?.maskedBankAccountNumber, "••••••7890")
        XCTAssertEqual(response.data.member?.organization?.name, "Koperasi Jaya Bersama")
    }

    func testShortBankAccountIsFullyMasked() {
        let details = MemberProfileDetails(
            id: 1,
            memberNo: nil,
            name: nil,
            email: nil,
            phone: nil,
            address: nil,
            status: nil,
            validationStatus: nil,
            joinedAt: nil,
            membershipTypeLabel: nil,
            bankName: "Bank",
            bankAccountNumber: "1234",
            organization: nil
        )
        XCTAssertEqual(details.maskedBankAccountNumber, "••••")
    }

    func testDecodeNotificationsWithUnreadAndReadStates() throws {
        let json = """
        [
          {"id": 1, "title": "Info Baru", "message": "Pesan 1", "created_at": "2026-12-01", "read_at": null},
          {"id": "n-2", "title": "Arsip", "body": "Pesan 2", "created_at": "2026-11-28", "read_at": "2026-11-29"}
        ]
        """

        let items = try decoder.decode([MemberNotificationItem].self, from: Data(json.utf8))
        XCTAssertEqual(items.count, 2)
        XCTAssertTrue(items[0].isUnread)
        XCTAssertEqual(items[0].message, "Pesan 1")
        XCTAssertFalse(items[1].isUnread)
        XCTAssertEqual(items[1].message, "Pesan 2")
    }
}
