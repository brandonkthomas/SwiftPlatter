// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "SwiftPlatter",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "SwiftPlatter", targets: ["SwiftPlatter"]),
    ],
    targets: [
        .target(
            name: "SwiftPlatter",
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(
            name: "SwiftPlatterTests",
            dependencies: ["SwiftPlatter"],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
    ]
)
