import Fluent
import Vapor

struct UserController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        let users = routes.grouped("users")
        users.post(use: create)
        users.get(use: index)
        users.get(":id", "listings", use: listingsForUser)
        users.get(":id", use: show)
    }

    private func create(req: Request) async throws -> Response {
        do {
            try CreateUserRequest.validate(content: req)
        } catch let abort as Abort {
            guard abort.status == .badRequest else { throw abort }
            throw Abort(.unprocessableEntity, reason: abort.reason)
        }
        let body = try req.content.decode(CreateUserRequest.self)
        let user = User(username: body.username, email: body.email)
        try await user.save(on: req.db)
        var response = try await UserResponse(user: user).encodeResponse(for: req)
        response.status = .created
        return response
    }

    private func index(req: Request) async throws -> [UserResponse] {
        let users = try await User.query(on: req.db)
            .sort(\.$createdAt, .descending)
            .all()
        return try users.map { try UserResponse(user: $0) }
    }

    private func show(req: Request) async throws -> UserResponse {
        guard let id = req.parameters.get("id", as: UUID.self) else {
            throw Abort(.badRequest)
        }
        guard let user = try await User.find(id, on: req.db) else {
            throw Abort(.notFound)
        }
        return try UserResponse(user: user)
    }

    private func listingsForUser(req: Request) async throws -> [ListingResponse] {
        guard let id = req.parameters.get("id", as: UUID.self) else {
            throw Abort(.badRequest)
        }
        guard try await User.find(id, on: req.db) != nil else {
            throw Abort(.notFound)
        }
        let listings = try await Listing.query(on: req.db)
            .filter(\.$seller.$id == id)
            .with(\.$seller)
            .sort(\.$createdAt, .descending)
            .all()
        return try listings.map { try ListingResponse(listing: $0) }
    }
}
