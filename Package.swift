// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "ReadMarkd",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "ReadMarkd", targets: ["ReadMarkd"])
    ],
    targets: [
        .target(
            name: "ReadMarkdCore",
            path: "Sources/ReadMarkdCore"
        ),
        .executableTarget(
            name: "ReadMarkd",
            dependencies: ["ReadMarkdCore"],
            path: "Sources/ReadMarkd"
        ),
        .testTarget(
            name: "ReadMarkdCoreTests",
            dependencies: ["ReadMarkdCore"],
            path: "Tests/ReadMarkdCoreTests"
        )
    ]
)
