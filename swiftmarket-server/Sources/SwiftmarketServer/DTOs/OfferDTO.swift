import Foundation
import Vapor

struct CreateOfferRequest: Content, Validatable {
    var buyerID: String
    var amount: Double

    static func validations(_ validations: inout Validations) {
        validations.add(
            "buyerID",
            as: String.self,
            is: .custom("must be a valid UUID") { UUID(uuidString: $0) != nil }
        )
        validations.add("amount", as: Double.self, is: .custom("must be greater than 0") { $0 > 0 })
    }

    var buyerUUID: UUID? {
        UUID(uuidString: buyerID)
    }
}

struct OfferCreatedResponse: Content {
    var id: UUID
    var listingTitle: String
    var amount: Double
    var status: String
}

struct AcceptOfferResponse: Content {
    var listingTitle: String
    var buyerUsername: String
    var amount: Double
}
