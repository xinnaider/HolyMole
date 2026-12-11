// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "HolyMole",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .executable(name: "HolyMole", targets: ["HolyMole"]),
    ],
    targets: [
        .executableTarget(
            name: "HolyMole",
            path: "Sources/HolyMole",
            swiftSettings: [
                .swiftLanguageMode(.v6),
            ]
        ),
    ]
)
