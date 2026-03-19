// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "swiftmarket-client",
    products: [
        .executable(name: "SwiftMarketClient", targets: ["SwiftMarketClient"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.3.0"),
    ],
    targets: [
        .executableTarget(
            name: "SwiftMarketClient",
            dependencies: [
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ]
        ),
    ]
)
