import Fluent
import Vapor

struct OfferController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        let listings = routes.grouped("listings").grouped(":listingID")
        listings.post("offers", use: createOffer)

        let offers = routes.grouped("offers")
        offers.post(":offerID", "accept", use: acceptOffer)
    }

    private func createOffer(req: Request) async throws -> Response {
        do {
            try CreateOfferRequest.validate(content: req)
        } catch let abort as Abort {
            guard abort.status == .badRequest else { throw abort }
            throw Abort(.unprocessableEntity, reason: abort.reason)
        }

        guard let listingID = req.parameters.get("listingID", as: UUID.self) else {
            throw Abort(.badRequest)
        }
        let body = try req.content.decode(CreateOfferRequest.self)
        guard let buyerUUID = body.buyerUUID else {
            throw Abort(.unprocessableEntity, reason: "buyerID must be a valid UUID")
        }

        guard let listing = try await Listing.find(listingID, on: req.db) else {
            throw Abort(.notFound, reason: "Listing not found.")
        }
        try await listing.$seller.load(on: req.db)
        guard let seller = listing.$seller.value else {
            throw Abort(.internalServerError)
        }

        guard let buyer = try await User.find(buyerUUID, on: req.db) else {
            throw Abort(.notFound, reason: "Buyer not found.")
        }

        if buyer.id == seller.id {
            throw Abort(.unprocessableEntity, reason: "Buyer cannot be the seller.")
        }

        let offer = Offer(
            amount: body.amount,
            status: "pending",
            listingID: listingID,
            buyerID: buyerUUID
        )
        try await offer.save(on: req.db)

        let response = OfferCreatedResponse(
            id: try offer.requireID(),
            listingTitle: listing.title,
            amount: offer.amount,
            status: offer.status
        )
        var res = try await response.encodeResponse(for: req)
        res.status = .created
        return res
    }

    private func acceptOffer(req: Request) async throws -> AcceptOfferResponse {
        guard let offerID = req.parameters.get("offerID", as: UUID.self) else {
            throw Abort(.badRequest)
        }
        guard let offer = try await Offer.find(offerID, on: req.db) else {
            throw Abort(.notFound, reason: "Offer not found.")
        }
        guard offer.status == "pending" else {
            throw Abort(.badRequest, reason: "Offer is not pending.")
        }

        try await offer.$listing.load(on: req.db)
        try await offer.$buyer.load(on: req.db)
        guard let listing = offer.$listing.value, let buyer = offer.$buyer.value else {
            throw Abort(.internalServerError)
        }

        offer.status = "accepted"
        try await offer.save(on: req.db)

        let listingUUID = try listing.requireID()
        let acceptedID = try offer.requireID()
        let siblings = try await Offer.query(on: req.db)
            .filter(\.$listing.$id == listingUUID)
            .all()
        for sibling in siblings {
            guard let sid = sibling.id, sid != acceptedID, sibling.status == "pending" else { continue }
            sibling.status = "rejected"
            try await sibling.save(on: req.db)
        }

        return AcceptOfferResponse(
            listingTitle: listing.title,
            buyerUsername: buyer.username,
            amount: offer.amount
        )
    }
}
