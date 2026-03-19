import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

struct APIClient: Sendable {
    static let defaultBaseURL = "http://localhost:8080"

    let baseURL: String

    init(baseURL: String = APIClient.defaultBaseURL) {
        self.baseURL = baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }

    private var jsonDecoder: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }

    private var jsonEncoder: JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }

    // MARK: - Public API

    func createUser(_ body: CreateUserRequest) async throws -> UserResponse {
        try await post(path: "/users", body: body, expectedStatus: 201)
    }

    func getUsers() async throws -> [UserResponse] {
        try await get(path: "/users")
    }

    func getUser(id: UUID) async throws -> UserResponse {
        try await get(path: "/users/\(id.uuidString)", notFoundMessage: "User not found.")
    }

    func getUserListings(userID: UUID) async throws -> [ListingResponse] {
        try await get(path: "/users/\(userID.uuidString)/listings", notFoundMessage: "User not found.")
    }

    func createListing(_ body: CreateListingRequest) async throws -> ListingResponse {
        try await post(path: "/listings", body: body, expectedStatus: 201)
    }

    func getListings(page: Int, category: String?, query: String?) async throws -> PagedListingResponse {
        var components = URLComponents(string: baseURL + "/listings")!
        var items: [URLQueryItem] = [
            URLQueryItem(name: "page", value: "\(max(1, page))"),
        ]
        if let category, !category.isEmpty {
            items.append(URLQueryItem(name: "category", value: category))
        }
        if let query, !query.isEmpty {
            items.append(URLQueryItem(name: "q", value: query))
        }
        components.queryItems = items
        guard let url = components.url else {
            throw APIError.serverError("Invalid listings URL")
        }
        return try await get(url: url, notFoundMessage: nil)
    }

    func getListing(id: UUID) async throws -> ListingResponse {
        try await get(path: "/listings/\(id.uuidString)", notFoundMessage: "Listing not found.")
    }

    func deleteListing(id: UUID) async throws {
        let url = try makeURL(path: "/listings/\(id.uuidString)")
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (_, response) = try await data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        switch status {
        case 204:
            return
        case 404:
            throw APIError.notFound("Listing not found.")
        default:
            try throwForStatus(status, data: nil, notFoundMessage: "Listing not found.")
        }
    }

    func createOffer(listingId: UUID, buyerId: UUID, amount: Double) async throws -> OfferCreatedResponse {
        let body = CreateOfferRequestBody(buyerID: buyerId.uuidString, amount: amount)
        return try await post(path: "/listings/\(listingId.uuidString)/offers", body: body, expectedStatus: 201)
    }

    func acceptOffer(offerId: UUID) async throws -> AcceptOfferResponse {
        let url = try makeURL(path: "/offers/\(offerId.uuidString)/accept")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200 ..< 300).contains(status) else {
            try throwForStatus(status, data: data, notFoundMessage: "Offer not found.")
        }
        do {
            return try jsonDecoder.decode(AcceptOfferResponse.self, from: data)
        } catch {
            throw APIError.decodingError(error)
        }
    }

    // MARK: - Core HTTP

    private func makeURL(path: String) throws -> URL {
        let p = path.hasPrefix("/") ? path : "/" + path
        guard let url = URL(string: baseURL + p) else {
            throw APIError.serverError("Invalid URL")
        }
        return url
    }

    private func get<T: Decodable>(path: String, notFoundMessage: String? = nil) async throws -> T {
        let url = try makeURL(path: path)
        return try await get(url: url, notFoundMessage: notFoundMessage)
    }

    private func get<T: Decodable>(url: URL, notFoundMessage: String? = nil) async throws -> T {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200 ..< 300).contains(status) else {
            try throwForStatus(status, data: data, notFoundMessage: notFoundMessage)
        }
        do {
            return try jsonDecoder.decode(T.self, from: data)
        } catch {
            throw APIError.decodingError(error)
        }
    }

    private func post<B: Encodable, T: Decodable>(path: String, body: B, expectedStatus: Int) async throws -> T {
        let url = try makeURL(path: path)
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = try jsonEncoder.encode(body)
        let (data, response) = try await data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == expectedStatus else {
            try throwForStatus(status, data: data, notFoundMessage: nil)
        }
        do {
            return try jsonDecoder.decode(T.self, from: data)
        } catch {
            throw APIError.decodingError(error)
        }
    }

    private func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await URLSession.shared.data(for: request)
        } catch let urlError as URLError {
            switch urlError.code {
            case .notConnectedToInternet, .cannotFindHost, .cannotConnectToHost, .timedOut, .networkConnectionLost:
                throw APIError.connectionFailed
            default:
                throw APIError.serverError(urlError.localizedDescription)
            }
        } catch {
            throw APIError.serverError(error.localizedDescription)
        }
    }

    private func throwForStatus(_ status: Int, data: Data?, notFoundMessage: String?) throws -> Never {
        let reason = parseServerReason(from: data)
        switch status {
        case 404:
            throw APIError.notFound(notFoundMessage ?? reason ?? "Resource not found.")
        case 409:
            throw APIError.conflict("A user with this username or email already exists.")
        case 422:
            let msg = reason.map { "Validation failed.\n\($0)" } ?? "Validation failed."
            throw APIError.validationFailed(msg)
        case 400:
            if let r = reason?.lowercased(),
               r.contains("unique") || r.contains("already exists") || r.contains("constraint")
            {
                throw APIError.conflict("A user with this username or email already exists.")
            }
            throw APIError.validationFailed(reason ?? "Bad request.")
        case 500 ... 599:
            if let r = reason?.lowercased(),
               r.contains("unique") || r.contains("constraint") || r.contains("already exists")
            {
                throw APIError.conflict("A user with this username or email already exists.")
            }
            throw APIError.serverError(reason ?? "Server error (\(status)).")
        default:
            throw APIError.serverError(reason ?? "Unexpected status \(status).")
        }
    }

    private func parseServerReason(from data: Data?) -> String? {
        guard let data, !data.isEmpty else { return nil }
        return try? jsonDecoder.decode(ServerError.self, from: data).reason
    }
}
