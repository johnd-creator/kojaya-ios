import XCTest
@testable import KojayaCore

final class MemberDuesAndLoansTests: XCTestCase {
    private let decoder = JSONDecoder()

    func testDecodeInvoicePageWithMetaPaginationAndDecimalAmounts() throws {
        let json = """
        {
          "data": [
            {
              "id": 12,
              "period": "2026-12",
              "amount": "50000.00",
              "paid_amount": 15000,
              "remaining_amount": "35000.00",
              "due_date": "2026-12-31",
              "status": "PARTIAL",
              "contribution_type": {
                "id": 1,
                "code": "WAJIB",
                "name": "Simpanan Wajib",
                "category": "wajib"
              }
            }
          ],
          "meta": {
            "current_page": 2,
            "last_page": 4,
            "per_page": 15,
            "total": 52
          }
        }
        """

        let page = try decoder.decode(MemberInvoicePage.self, from: Data(json.utf8))

        XCTAssertEqual(page.currentPage, 2)
        XCTAssertEqual(page.lastPage, 4)
        XCTAssertEqual(page.total, 52)
        XCTAssertEqual(page.data.count, 1)
        XCTAssertEqual(page.data[0].amount, Decimal(string: "50000.00"))
        XCTAssertEqual(page.data[0].paidAmount, Decimal(string: "15000"))
        XCTAssertEqual(page.data[0].remainingAmount, Decimal(string: "35000.00"))
        XCTAssertEqual(page.data[0].statusLabel, "Sebagian")
    }

    func testDecodeEmptyInvoicePage() throws {
        let json = """
        {"data":[],"current_page":1,"last_page":1,"per_page":15,"total":0}
        """

        let page = try decoder.decode(MemberInvoicePage.self, from: Data(json.utf8))

        XCTAssertTrue(page.data.isEmpty)
        XCTAssertEqual(page.total, 0)
    }

    func testDecodeLoanPageWithExactDecimals() throws {
        let json = """
        {
          "data": [
            {
              "id": 7,
              "loan_type_id": 2,
              "reference_no": "LN-FIX-007",
              "principal_amount": "5000000.50",
              "installment_amount": 500000,
              "total_amount": "5500000.50",
              "outstanding_amount": "2500000.25",
              "term_months": 11,
              "first_due_date": "2027-01-15",
              "status": "ACTIVE",
              "approval_stage": "completed",
              "loan_type": {
                "id": 2,
                "code": "REG",
                "name": "Pinjaman Reguler",
                "description": null
              }
            }
          ],
          "current_page": 1,
          "last_page": 1,
          "per_page": 15,
          "total": 1
        }
        """

        let page = try decoder.decode(MemberLoanPage.self, from: Data(json.utf8))

        XCTAssertEqual(page.data.count, 1)
        XCTAssertEqual(page.data[0].principalAmount, Decimal(string: "5000000.50"))
        XCTAssertEqual(page.data[0].outstandingAmount, Decimal(string: "2500000.25"))
        XCTAssertEqual(page.data[0].statusLabel, "Aktif")
        XCTAssertEqual(page.data[0].loanType?.name, "Pinjaman Reguler")
    }
}
