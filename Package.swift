// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MuniRegles",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "MuniReglesCore", targets: ["MuniReglesCore"]),
        .library(name: "MuniReglesInterop", targets: ["MuniReglesInterop"]),
        .executable(name: "muni-regles-cli", targets: ["MuniReglesCLI"])
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-testing.git", from: "0.7.0"),
        .package(url: "https://github.com/Macthieu/OrchivisteKit.git", exact: "0.2.0")
    ],
    targets: [
        .target(name: "MuniReglesCore"),
        .target(
            name: "MuniReglesInterop",
            dependencies: [
                "MuniReglesCore",
                .product(name: "OrchivisteKitContracts", package: "OrchivisteKit")
            ]
        ),
        .executableTarget(
            name: "MuniReglesCLI",
            dependencies: [
                "MuniReglesInterop",
                .product(name: "OrchivisteKitContracts", package: "OrchivisteKit"),
                .product(name: "OrchivisteKitInterop", package: "OrchivisteKit")
            ]
        ),
        .testTarget(
            name: "MuniReglesTests",
            dependencies: [
                "MuniReglesCore",
                "MuniReglesInterop",
                .product(name: "OrchivisteKitContracts", package: "OrchivisteKit"),
                .product(name: "Testing", package: "swift-testing")
            ]
        )
    ]
)
