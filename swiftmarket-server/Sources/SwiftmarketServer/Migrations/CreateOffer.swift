import Fluent

struct CreateOffer: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema(Offer.schema)
            .id()
            .field("amount", .double, .required)
            .field("status", .string, .required)
            .field("listing_id", .uuid, .required, .references(Listing.schema, .id, onDelete: .cascade))
            .field("buyer_id", .uuid, .required, .references(User.schema, .id, onDelete: .cascade))
            .field("created_at", .datetime)
            .create()
    }

    func revert(on database: any Database) async throws {
        try await database.schema(Offer.schema).delete()
    }
}
