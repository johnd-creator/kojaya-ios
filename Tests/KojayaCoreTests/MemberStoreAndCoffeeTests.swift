import XCTest
@testable import KojayaCore

final class MemberStoreAndCoffeeTests: XCTestCase {
    private let decoder = JSONDecoder()

    func testIncompleteProductDoesNotImplyFreeOrAvailable() throws {
        let noPrice = Data(#"{"id":"demo","name":"Contoh","stock":1}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(MemberCatalogItem.self, from: noPrice))
        let noStock = Data(#"{"id":"demo","name":"Contoh","price":15000}"#.utf8)
        XCTAssertFalse(try JSONDecoder().decode(MemberCatalogItem.self, from: noStock).isAvailable)
    }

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

    /// Regression test (P1): Laravel `MemberStoreController::formatProduct` and
    /// `MemberCoffeeOrderController::formatProduct` serialize product IDs as strings
    /// (including UUIDs). Ensure IDs are decoded verbatim without failing.
    func testDecodeBackendStoreCatalogAndCoffeeMenuWithStringAndUUIDIDs() throws {
        let storeJSON = """
        {
          "data": {
            "categories": ["Semua", "Sembako"],
            "items": [
              {
                "id": "0195c8a2-7b3d-7e11-9c4f-2a6b8d10e4f2",
                "name": "Beras 5kg",
                "description": "Cap Koperasi 5kg",
                "price": 68000,
                "category": "Sembako",
                "stock": 5,
                "sku": "BRS-5KG",
                "unit": "sak",
                "image_url": null
              },
              {
                "id": "42",
                "name": "Minyak Goreng 1L",
                "description": "Pouch 1L",
                "price": "18000.00",
                "category": "Sembako",
                "stock": 0,
                "sku": "MYK-1L",
                "unit": "pcs",
                "image_url": null
              }
            ]
          }
        }
        """
        let storeResponse = try decoder.decode(MemberCatalogResponse.self, from: Data(storeJSON.utf8))
        XCTAssertEqual(storeResponse.data.items.count, 2)
        XCTAssertEqual(storeResponse.data.items[0].id, "0195c8a2-7b3d-7e11-9c4f-2a6b8d10e4f2")
        XCTAssertEqual(storeResponse.data.items[0].price, Decimal(string: "68000"))
        XCTAssertTrue(storeResponse.data.items[0].isAvailable)
        XCTAssertEqual(storeResponse.data.items[1].id, "42")
        XCTAssertEqual(storeResponse.data.items[1].price, Decimal(string: "18000.00"))
        XCTAssertFalse(storeResponse.data.items[1].isAvailable)

        let coffeeJSON = """
        {
          "data": {
            "categories": ["Semua", "Signature", "Espresso", "Non-Coffee"],
            "items": [
              {
                "id": "0195c8a2-9999-7000-8000-abcdef123456",
                "name": "Es Kopi Susu Kojaya",
                "description": "Signature Iced",
                "price": 18000,
                "category": "Signature",
                "stock": 25,
                "image_url": null
              }
            ],
            "options": {
              "sugar_levels": ["Normal", "Less Sugar", "No Sugar"],
              "ice_levels": ["Normal", "Less Ice", "Warm"],
              "cup_sizes": [{"label": "Reguler", "price_delta": 0}]
            }
          }
        }
        """
        let coffeeResponse = try decoder.decode(MemberCatalogResponse.self, from: Data(coffeeJSON.utf8))
        XCTAssertEqual(coffeeResponse.data.items.count, 1)
        XCTAssertEqual(coffeeResponse.data.items[0].id, "0195c8a2-9999-7000-8000-abcdef123456")
        XCTAssertEqual(coffeeResponse.data.items[0].name, "Es Kopi Susu Kojaya")
        XCTAssertEqual(coffeeResponse.data.items[0].price, Decimal(string: "18000"))
        XCTAssertTrue(coffeeResponse.data.items[0].isAvailable)
    }
}
