import XCTest
@testable import KojayaCore

final class ReviewFixesTests: XCTestCase {
    func testAppRuntimeConfigDefaultsToSimulationAndFailsClosedOnInvalidQA() {
        XCTAssertEqual(AppRuntimeConfig.resolve(infoDictionary: nil), .simulation)
        XCTAssertEqual(AppRuntimeConfig.resolve(infoDictionary: [:]), .simulation)

        let qaMode = AppRuntimeConfig.resolve(infoDictionary: [
            AppRuntimeConfig.baseURLKey: "https://qa.example.org",
            AppRuntimeConfig.allowedHostsKey: "qa.example.org, staging.example.org"
        ])
        guard case .qa(let env) = qaMode else {
            return XCTFail("Expected valid QA mode, got \(qaMode)")
        }
        XCTAssertEqual(env.loginURL.absoluteString, "https://qa.example.org/api/auth/login")

        let insecureMode = AppRuntimeConfig.resolve(infoDictionary: [
            AppRuntimeConfig.baseURLKey: "http://qa.example.org",
            AppRuntimeConfig.allowedHostsKey: "qa.example.org"
        ])
        XCTAssertEqual(insecureMode, .invalidQAConfiguration(.insecureScheme))

        let disallowedMode = AppRuntimeConfig.resolve(infoDictionary: [
            AppRuntimeConfig.baseURLKey: "https://untrusted.example.org",
            AppRuntimeConfig.allowedHostsKey: "qa.example.org"
        ])
        XCTAssertEqual(disallowedMode, .invalidQAConfiguration(.hostNotAllowed))
    }

    func testInvoiceOmitsClientSideRemainingAmountCalculation() throws {
        let json = """
        {
          "id": 5,
          "period": "2026-12",
          "amount": "50000.00",
          "paid_amount": "15000.00",
          "due_date": "2026-12-31",
          "status": "PARTIAL"
        }
        """

        let invoice = try JSONDecoder().decode(MemberInvoice.self, from: Data(json.utf8))
        XCTAssertEqual(invoice.amount, Decimal(string: "50000.00"))
        XCTAssertEqual(invoice.paidAmount, Decimal(string: "15000.00"))
        XCTAssertNil(invoice.remainingAmount)
    }

    func testDecodePaymentsEndpointResponse() throws {
        let json = """
        {
          "data": [
            {
              "id": 22,
              "invoice_id": 5,
              "amount": "50000.00",
              "payment_method": "QRIS",
              "paid_at": "2026-11-28",
              "status": "APPROVED",
              "reference_no": "PAY-22",
              "receipt_no": "RCP-22",
              "has_proof": false,
              "has_receipt": true
            }
          ],
          "current_page": 1,
          "last_page": 1,
          "per_page": 15,
          "total": 1
        }
        """

        let page = try JSONDecoder().decode(MemberPaymentPage.self, from: Data(json.utf8))
        XCTAssertEqual(page.data.count, 1)
        XCTAssertEqual(page.data[0].amount, Decimal(string: "50000.00"))
        XCTAssertEqual(page.data[0].statusLabel, "Disetujui")
        XCTAssertTrue(page.data[0].hasReceipt)
    }

    @MainActor
    func testFeatureStoreLoadsAndResetsCleanlyAcrossAccounts() async {
        var didExpire = false
        let store = MemberFeatureStore(
            dataService: SimulatedMemberDataService(),
            tokenProvider: { "fixture-token" },
            onUnauthorized: { didExpire = true }
        )

        await store.loadSavings()
        await store.loadPayments()
        guard case .ready = store.savingsState,
              case .ready = store.paymentsState else {
            return XCTFail("Expected savings and payments loaded")
        }

        store.reset()
        XCTAssertEqual(store.savingsState, .loading)
        XCTAssertEqual(store.paymentsState, .loading)
        XCTAssertFalse(didExpire)
    }
}
