// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "Gallery",
    platforms: [.macOS(.v26)],
    dependencies: [.package(name: "ThawUI", path: "..")],
    targets: [
        .executableTarget(
            name: "Gallery",
            dependencies: [.product(name: "ThawUI", package: "ThawUI")],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
    ]
)
