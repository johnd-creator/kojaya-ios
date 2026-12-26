import XCTest
@testable import KojayaCore

final class MemberSavingsTests: XCTestCase {
    private let decoder = JSONDecoder()

    func testMalformedAmountsAndIncompleteSummariesAreNotDisplayedAsZero() throws {
        for raw in ["25oops", "1,000", "1.2.3"] {
            XCTAssertThrowsError(try decoder.decode(ExactDecimal.self, from: JSONEncoder().encode(raw)))
        }
        let incomplete = Data(#"{"data":{"total_balance":0}}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(SavingsSummaryResponse.self, from: incomplete))
        XCTAssertTrue(RupiahFormatter.format(Decimal(string: "12500.25")!).contains(",25"))
    }

    func testDecodeSavingsSummaryWithNumericAndStringDecimals() throws {
        let json = """
        {
          "data": {
            "total_balance": "9876543210.50",
            "total_paid": 1250000,
            "pending_invoices": 2,
            "pending_invoice_amount": "100000.00"
          }
        }
        """

        let response = try decoder.decode(SavingsSummaryResponse.self, from: Data(json.utf8))

        XCTAssertEqual(response.data.totalBalance, Decimal(string: "9876543210.50"))
        XCTAssertEqual(response.data.totalPaid, Decimal(string: "1250000"))
        XCTAssertEqual(response.data.pendingInvoices, 2)
        XCTAssertEqual(response.data.pendingInvoiceAmount, Decimal(string: "100000.00"))
    }

    func testDecodeSavingsLedgerPageWithNullableContributionType() throws {
        let json = """
        {
          "data": [
            {
              "id": 10,
              "entry_type": "CREDIT",
              "ledger_scope": "savings",
              "category": "wajib",
              "contribution_type": {
                "id": 2,
                "code": "WAJIB",
                "name": "Simpanan Wajib",
                "category": "wajib"
              },
              "description": "Simpanan wajib simulasi",
              "posted_at": "2026-12-01",
              "debit": 0,
              "credit": 50000,
              "balance_delta": 50000
            },
            {
              "id": 11,
              "entry_type": "DEBIT",
              "description": "Penyesuaian",
              "posted_at": "2026-12-02",
              "debit": "12500.25",
              "credit": 0,
              "balance_delta": "-12500.25"
            }
          ],
          "current_page": 1,
          "last_page": 1,
          "per_page": 20,
          "total": 2
        }
        """

        let page = try decoder.decode(SavingsLedgerPage.self, from: Data(json.utf8))

        XCTAssertEqual(page.data.count, 2)
        XCTAssertEqual(page.data[0].contributionType?.name, "Simpanan Wajib")
        XCTAssertEqual(page.data[0].balanceDelta, Decimal(string: "50000"))
        XCTAssertNil(page.data[1].contributionType)
        XCTAssertEqual(page.data[1].debit, Decimal(string: "12500.25"))
        XCTAssertEqual(page.data[1].balanceDelta, Decimal(string: "-12500.25"))
    }

    func testDecodeEmptySavingsLedgerPage() throws {
        let json = """
        {"data":[],"current_page":1,"last_page":1,"per_page":20,"total":0}
        """

        let page = try decoder.decode(SavingsLedgerPage.self, from: Data(json.utf8))

        XCTAssertTrue(page.data.isEmpty)
        XCTAssertEqual(page.total, 0)
    }

    func testDecodeRejectsInvalidDecimalString() {
        let json = """
        {"data":{"total_balance":"bukan-angka"}}
        """

        XCTAssertThrowsError(try decoder.decode(SavingsSummaryResponse.self, from: Data(json.utf8)))
    }
}
