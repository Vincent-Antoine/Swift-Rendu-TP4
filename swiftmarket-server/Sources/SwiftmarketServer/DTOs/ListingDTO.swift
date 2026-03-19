import Foundation
import Vapor

struct CreateListingRequest: Content, Validatable {
    var title: String
    var description: String
    var price: Double
    var category: String
    var sellerID: String

    static func validations(_ validations: inout Validations) {
        validations.add("title", as: String.self, is: !.empty)
        validations.add("price", as: Double.self, is: .custom("must be greater than 0") { $0 > 0 })
        validations.add(
            "category",
            as: String.self,
            is: .in("electronics", "clothing", "furniture", "other")
        )
        validations.add(
            "sellerID",
            as: String.self,
            is: .custom("must be a valid UUID") { UUID(uuidString: $0) != nil }
        )
    }

    var sellerUUID: UUID? {
        UUID(uuidString: sellerID)
    }
}

struct ListingResponse: Content {
    var id: UUID
    var title: String
    var description: String
    var price: Double
    var category: String
    var seller: UserResponse
    var createdAt: Date?

    init(listing: Listing) throws {
        guard let id = listing.id else {
            throw Abort(.internalServerError)
        }
        guard let sellerUser = listing.$seller.value else {
            throw Abort(.internalServerError, reason: "Seller relation must be loaded")
        }
        self.id = id
        self.title = listing.title
        self.description = listing.description
        self.price = listing.price
        self.category = listing.category
        self.seller = try UserResponse(user: sellerUser)
        self.createdAt = listing.createdAt
    }
}

struct PagedListingResponse: Content {
    var items: [ListingResponse]
    var page: Int
    var totalPages: Int
    var totalCount: Int
}
