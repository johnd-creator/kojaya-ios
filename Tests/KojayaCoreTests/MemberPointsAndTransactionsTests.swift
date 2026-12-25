import XCTest
@testable import KojayaCore

final class MemberPointsAndTransactionsTests: XCTestCase {
    private let decoder = JSONDecoder()

    func testDecodePointsBalanceAndHistoryWithStringAndIntIDs() throws {
        let balanceJSON = """
        {
          "success": true,
          "data": {
            "total_points": 320,
            "points_earned": 400,
            "points_redeemed": 80,
            "member_tier": "Silver",
            "next_tier": "Gold",
            "points_to_next_tier": 180
          }
        }
        """
        let balance = try decoder.decode(PointsBalanceResponse.self, from: Data(balanceJSON.utf8))
        XCTAssertEqual(balance.data.totalPoints, 320)
        XCTAssertEqual(balance.data.nextTier, "Gold")

        let historyJSON = """
        {
          "data": [
            {
              "id": 101,
              "transaction_date": "2026-12-10",
              "transaction_type": "EARNED",
              "points": 50,
              "balance_before": 270,
              "balance_after": 320,
              "description": "Bonus ketepatan waktu"
            },
            {
              "id": "pt-102",
              "transaction_date": "2026-12-11",
              "transaction_type": "REDEEMED",
              "points": 20,
              "balance_before": 320,
              "balance_after": 300,
              "description": "Penukaran hadiah"
            }
          ],
          "current_page": 1,
          "last_page": 1,
          "per_page": 15,
          "total": 2
        }
        """
        let history = try decoder.decode(PointHistoryPage.self, from: Data(historyJSON.utf8))
        XCTAssertEqual(history.data.count, 2)
        XCTAssertEqual(history.data[0].id, "101")
        XCTAssertTrue(history.data[0].isCredit)
        XCTAssertEqual(history.data[1].id, "pt-102")
        XCTAssertFalse(history.data[1].isCredit)
    }

    func testDecodeUnifiedTransactionsWithDecimalAmountsAndPagination() throws {
        let json = """
        {
          "data": [
            {
              "id": "pos-1",
              "source": "pos",
              "title": "Belanja Toko",
              "subtitle": "DEMO-001",
              "amount": "125500.50",
              "date": "2026-12-12",
              "status": "COMPLETED",
              "is_pos": true
            }
          ],
          "summary": {
            "total_count": 1,
            "pos_count": 1,
            "payment_count": 0,
            "total_amount": "125500.50"
          },
          "meta": {
            "current_page": 1,
            "per_page": 20,
            "total": 1,
            "last_page": 1
          }
        }
        """
        let response = try decoder.decode(UnifiedTransactionsResponse.self, from: Data(json.utf8))
        XCTAssertEqual(response.data.count, 1)
        XCTAssertEqual(response.data[0].amount, Decimal(string: "125500.50"))
        XCTAssertTrue(response.data[0].isPOS)
        XCTAssertEqual(response.summary?.totalAmount, Decimal(string: "125500.50"))
        XCTAssertEqual(response.meta?.lastPage, 1)
    }
}
