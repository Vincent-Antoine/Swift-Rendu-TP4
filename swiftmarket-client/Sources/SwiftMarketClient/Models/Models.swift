import Foundation

struct UserResponse: Codable, Sendable {
    var id: UUID
    var username: String
    var email: String
    var createdAt: Date?
}

struct CreateUserRequest: Codable, Sendable {
    var username: String
    var email: String
}

struct ListingResponse: Codable, Sendable {
    var id: UUID
    var title: String
    var description: String
    var price: Double
    var category: String
    var seller: UserResponse
    var createdAt: Date?
}

struct CreateListingRequest: Codable, Sendable {
    var title: String
    var description: String
    var price: Double
    var category: String
    var sellerID: String
}

struct PagedListingResponse: Codable, Sendable {
    var items: [ListingResponse]
    var page: Int
    var totalPages: Int
    var totalCount: Int
}

struct ServerError: Codable, Sendable {
    var reason: String?
    var error: Bool?
}

struct OfferCreatedResponse: Codable, Sendable {
    var id: UUID
    var listingTitle: String
    var amount: Double
    var status: String
}

struct AcceptOfferResponse: Codable, Sendable {
    var listingTitle: String
    var buyerUsername: String
    var amount: Double
}

struct CreateOfferRequestBody: Codable, Sendable {
    var buyerID: String
    var amount: Double
}
