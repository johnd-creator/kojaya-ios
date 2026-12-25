import Foundation

/// Read-only product item shared by Toko (`/store/catalog`) and Kopi (`/coffee/menu`).
///
/// Backend Laravel serializes product IDs as strings (including UUIDs) via
/// `MemberStoreController::formatProduct` and `MemberCoffeeOrderController::formatProduct`.
struct MemberCatalogItem: Identifiable, Decodable, Equatable, Sendable {
    let id: String
    let name: String
    let sku: String?
    let category: String?
    let price: Decimal
    let stock: Int?
    let isAvailable: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case sku
        case category
        case price
        case sellingPrice = "selling_price"
        case stock
        case isAvailable = "is_available"
    }

    init(
        id: String,
        name: String,
        sku: String? = nil,
        category: String? = nil,
        price: Decimal,
        stock: Int? = nil,
        isAvailable: Bool = true
    ) {
        self.id = id
        self.name = name
        self.sku = sku
        self.category = category
        self.price = price
        self.stock = stock
        self.isAvailable = isAvailable
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        sku = try container.decodeIfPresent(String.self, forKey: .sku)
        if let categoryName = try? container.decode(String.self, forKey: .category) {
            category = categoryName
        } else {
            category = nil
        }
        if let primaryPrice = try container.decodeIfPresent(ExactDecimal.self, forKey: .price)?.value {
            price = primaryPrice
        } else if let sellingPrice = try container.decodeIfPresent(ExactDecimal.self, forKey: .sellingPrice)?.value {
            price = sellingPrice
        } else {
            price = 0
        }
        stock = try container.decodeIfPresent(Int.self, forKey: .stock)
        if let explicitAvailability = try container.decodeIfPresent(Bool.self, forKey: .isAvailable) {
            isAvailable = explicitAvailability
        } else if let stock {
            isAvailable = stock > 0
        } else {
            isAvailable = true
        }
    }
}

enum MemberCatalogState: Equatable, Sendable {
    case loading
    case empty
    case restricted(String)
    case failed(String)
    case ready(items: [MemberCatalogItem])
}
