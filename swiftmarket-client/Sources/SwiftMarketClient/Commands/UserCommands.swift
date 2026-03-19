import ArgumentParser
import Foundation

struct CreateUserCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "create-user",
        abstract: "Create a new user account"
    )

    @Option(name: .long, help: "Unique username")
    var username: String

    @Option(name: .long, help: "Email address")
    var email: String

    func run() async throws {
        let api = APIClient()
        do {
            let user = try await api.createUser(CreateUserRequest(username: username, email: email))
            print("User created successfully.")
            print("ID:       \(user.id.uuidString)")
            print("Username: \(user.username)")
            print("Email:    \(user.email)")
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}

struct UsersCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "users",
        abstract: "List all users"
    )

    func run() async throws {
        let api = APIClient()
        do {
            let users = try await api.getUsers()
            print("Users (\(users.count))")
            print(tableDivider)
            print("\(padField("ID", width: 38))\(padField("Username", width: 12))\(padField("Email", width: 22, truncate: true))")
            for u in users {
                let idCol = padField(u.id.uuidString, width: 38, truncate: false)
                let nameCol = padField(u.username, width: 12)
                let mailCol = padField(u.email, width: 22)
                print("\(idCol)\(nameCol)\(mailCol)")
            }
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}

struct UserCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "user",
        abstract: "Show a user profile"
    )

    @Argument(help: "User ID (UUID)")
    var id: UUID

    func run() async throws {
        let api = APIClient()
        do {
            let user = try await api.getUser(id: id)
            print(user.username)
            print("Email:        \(user.email)")
            print("Member since: \(formatDate(user.createdAt))")
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}

struct UserListingsCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "user-listings",
        abstract: "List all listings by a user"
    )

    @Argument(help: "Seller user ID (UUID)")
    var userID: UUID

    func run() async throws {
        let api = APIClient()
        do {
            let user = try await api.getUser(id: userID)
            let listings = try await api.getUserListings(userID: userID)
            print("Listings by \(user.username) (\(listings.count))")
            print(tableDivider)
            print(
                "\(padField("ID", width: 38))\(padField("Title", width: 20))\(padField("Price", width: 12))\(padField("Category", width: 13))"
            )
            for l in listings {
                print(
                    "\(padField(shortUUID(l.id), width: 38))\(padField(l.title, width: 20))\(padField(formatPriceEUR(l.price), width: 12))\(padField(l.category, width: 13))"
                )
            }
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}
