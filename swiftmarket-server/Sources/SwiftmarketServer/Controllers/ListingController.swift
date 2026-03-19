import Fluent
import Vapor

struct ListingController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        let listings = routes.grouped("listings")
        listings.get(use: index)
        listings.post(use: create)
        listings.get(":id", use: show)
        listings.delete(":id", use: delete)
    }

    private func create(req: Request) async throws -> Response {
        do {
            try CreateListingRequest.validate(content: req)
        } catch let abort as Abort {
            guard abort.status == .badRequest else { throw abort }
            throw Abort(.unprocessableEntity, reason: abort.reason)
        }
        let body = try req.content.decode(CreateListingRequest.self)
        guard let sellerUUID = body.sellerUUID else {
            throw Abort(.unprocessableEntity, reason: "sellerID must be a valid UUID")
        }
        guard try await User.find(sellerUUID, on: req.db) != nil else {
            throw Abort(.notFound, reason: "Seller not found")
        }
        let listing = Listing(
            title: body.title,
            description: body.description,
            price: body.price,
            category: body.category,
            sellerID: sellerUUID
        )
        try await listing.save(on: req.db)
        try await listing.$seller.load(on: req.db)
        var response = try await ListingResponse(listing: listing).encodeResponse(for: req)
        response.status = .created
        return response
    }

    private func index(req: Request) async throws -> PagedListingResponse {
        let perPage = 20
        let page = max(1, req.query[Int.self, at: "page"] ?? 1)

        var query = Listing.query(on: req.db)

        if let category = req.query[String.self, at: "category"], !category.isEmpty {
            query = query.filter(\.$category == category)
        }

        if let q = req.query[String.self, at: "q"], !q.isEmpty {
            query = query.group(.or) { group in
                group.filter(\.$title, .contains(inverse: false, .anywhere), q)
                group.filter(\.$description, .contains(inverse: false, .anywhere), q)
            }
        }

        let totalCount = try await query.count()
        let totalPages = perPage > 0 ? (totalCount + perPage - 1) / perPage : 0
        let start = (page - 1) * perPage

        let models = try await query
            .with(\.$seller)
            .sort(\.$createdAt, .descending)
            .range(start..<(start + perPage))
            .all()

        let items = try models.map { try ListingResponse(listing: $0) }
        return PagedListingResponse(
            items: items,
            page: page,
            totalPages: totalPages,
            totalCount: totalCount
        )
    }

    private func show(req: Request) async throws -> ListingResponse {
        guard let id = req.parameters.get("id", as: UUID.self) else {
            throw Abort(.badRequest)
        }
        guard let listing = try await Listing.find(id, on: req.db) else {
            throw Abort(.notFound)
        }
        try await listing.$seller.load(on: req.db)
        return try ListingResponse(listing: listing)
    }

    private func delete(req: Request) async throws -> Response {
        guard let id = req.parameters.get("id", as: UUID.self) else {
            throw Abort(.badRequest)
        }
        guard let listing = try await Listing.find(id, on: req.db) else {
            throw Abort(.notFound)
        }
        try await listing.delete(on: req.db)
        return Response(status: .noContent)
    }
}
