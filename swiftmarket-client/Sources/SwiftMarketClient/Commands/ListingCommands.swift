import ArgumentParser
import Foundation

struct ListingsCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "listings",
        abstract: "Browse listings (paginated, optional filters)"
    )

    @Option(name: .long, help: "Page number")
    var page: Int = 1

    @Option(name: .long, help: "Filter by category")
    var category: String?

    @Option(name: .long, help: "Search in title and description")
    var query: String?

    func run() async throws {
        let api = APIClient()
        do {
            let paged = try await api.getListings(page: page, category: category, query: query)
            let hasFilters = (category != nil && !(category ?? "").isEmpty)
                || (query != nil && !(query ?? "").isEmpty)

            if paged.items.isEmpty {
                print("No listings found.")
                return
            }

            let usePageHeader = !hasFilters && paged.totalPages > 1
            if usePageHeader {
                print("Listings (page \(paged.page)/\(paged.totalPages) — \(paged.totalCount) results)")
            } else {
                print("Listings (\(paged.totalCount) results)")
            }
            print(tableDivider)
            print(
                "\(padField("ID", width: 38))\(padField("Title", width: 18))\(padField("Price", width: 12))\(padField("Category", width: 13))\(padField("Seller", width: 12))"
            )
            for l in paged.items {
                print(
                    "\(padField(shortUUID(l.id), width: 38))\(padField(l.title, width: 18))\(padField(formatPriceEUR(l.price), width: 12))\(padField(l.category, width: 13))\(padField(l.seller.username, width: 12))"
                )
            }
            print(tableDivider)
            if usePageHeader, paged.page < paged.totalPages {
                print("Next page: swift run SwiftMarketClient listings --page \(paged.page + 1)")
            }
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}

struct ListingCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "listing",
        abstract: "Show listing details"
    )

    @Argument(help: "Listing ID (UUID)")
    var listingID: UUID

    func run() async throws {
        let api = APIClient()
        do {
            let l = try await api.getListing(id: listingID)
            print(l.title)
            print(String(repeating: "─", count: 41))
            print("Price:       \(formatPriceEUR(l.price))")
            print("Category:    \(l.category)")
            print("Description: \(l.description)")
            print("Seller:      \(l.seller.username) (\(l.seller.email))")
            print("Posted:      \(formatDate(l.createdAt))")
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}

struct PostCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "post",
        abstract: "Create a new listing"
    )

    @Option(name: .long, help: "Listing title")
    var title: String

    @Option(name: .customLong("desc"), help: "Description")
    var desc: String

    @Option(name: .long, help: "Price")
    var price: Double

    @Option(name: .long, help: "Category (electronics, clothing, furniture, other)")
    var category: String

    @Option(name: .long, help: "Seller user ID (UUID)")
    var seller: UUID

    func run() async throws {
        let api = APIClient()
        let body = CreateListingRequest(
            title: title,
            description: desc,
            price: price,
            category: category,
            sellerID: seller.uuidString
        )
        do {
            let l = try await api.createListing(body)
            print("Listing created successfully.")
            print("ID:          \(l.id.uuidString)")
            print("Title:       \(l.title)")
            print("Price:       \(formatPriceEUR(l.price))")
            print("Category:    \(l.category)")
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}

struct DeleteCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "delete",
        abstract: "Delete a listing"
    )

    @Argument(help: "Listing ID (UUID)")
    var listingID: UUID

    func run() async throws {
        let api = APIClient()
        do {
            let listing = try await api.getListing(id: listingID)
            try await api.deleteListing(id: listingID)
            print("Listing \"\(listing.title)\" deleted.")
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}
