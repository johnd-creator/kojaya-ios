import XCTest
@testable import KojayaCore

final class MemberStoreAndCoffeeTests: XCTestCase {
    private let decoder = JSONDecoder()

    func testDecodeStoreCreditAccountPositiveAndNegative() throws {
        let positiveJSON = """
        {
          "data": {
            "id": 1,
            "balance": 150000,
            "credit_limit": 500000,
            "available_credit": 650000,
            "available_spending": 650000,
            "balance_label": "Saldo tersimpan",
            "status": "active",
            "status_label": "Aktif",
            "is_negative": false
          }
        }
        """
        let positive = try decoder.decode(MemberStoreAccountResponse.self, from: Data(positiveJSON.utf8))
        XCTAssertEqual(positive.data.balance, Decimal(string: "150000"))
        XCTAssertEqual(positive.data.availableSpending, Decimal(string: "650000"))
        XCTAssertFalse(positive.data.isNegative)

        let negativeJSON = """
        {
          "data": {
            "id": 2,
            "balance": -45000,
            "credit_limit": 300000,
            "available_credit": 255000,
            "available_spending": 255000,
            "balance_label": "Pemakaian/utang toko",
            "status": "active",
            "status_label": "Aktif",
            "is_negative": true
          }
        }
        """
        let negative = try decoder.decode(MemberStoreAccountResponse.self, from: Data(negativeJSON.utf8))
        XCTAssertEqual(negative.data.balance, Decimal(string: "-45000"))
        XCTAssertTrue(negative.data.isNegative)
        XCTAssertEqual(negative.data.balanceLabel, "Pemakaian/utang toko")
    }

    func testDecodeCatalogItemWithSellingPriceAndStockAvailability() throws {
        let json = """
        [
          {"id": 1, "name": "Beras 5kg", "category": "Sembako", "selling_price": "68000.00", "stock": 5},
          {"id": 2, "name": "Kopi Signature", "category": "Signature", "price": 18000, "stock": 0}
        ]
        """
        let items = try decoder.decode([MemberCatalogItem].self, from: Data(json.utf8))
        XCTAssertEqual(items.count, 2)
        XCTAssertEqual(items[0].price, Decimal(string: "68000.00"))
        XCTAssertTrue(items[0].isAvailable)
        XCTAssertEqual(items[1].price, Decimal(string: "18000"))
        XCTAssertFalse(items[1].isAvailable)
    }
}
