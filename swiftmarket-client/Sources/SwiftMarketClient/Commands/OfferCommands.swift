import ArgumentParser
import Foundation

struct OfferCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "offer",
        abstract: "Submit an offer on a listing"
    )

    @Argument(help: "Listing ID (UUID)")
    var listingID: UUID

    @Option(name: .long, help: "Offer amount")
    var amount: Double

    @Option(name: .long, help: "Buyer user ID (UUID)")
    var buyer: UUID

    func run() async throws {
        let api = APIClient()
        do {
            let o = try await api.createOffer(listingId: listingID, buyerId: buyer, amount: amount)
            print("Offer sent successfully.")
            print("ID:          \(o.id.uuidString)")
            print("Listing: \(o.listingTitle)")
            print("Amount:  \(formatPriceEUR(o.amount))")
            print("Status:  \(o.status)")
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}

struct AcceptCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "accept",
        abstract: "Accept a pending offer"
    )

    @Argument(help: "Offer ID (UUID)")
    var offerID: UUID

    func run() async throws {
        let api = APIClient()
        do {
            let r = try await api.acceptOffer(offerId: offerID)
            print("Offer accepted.")
            print("Listing: \(r.listingTitle)")
            print("Buyer:   \(r.buyerUsername)")
            print("Amount:  \(formatPriceEUR(r.amount))")
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}
