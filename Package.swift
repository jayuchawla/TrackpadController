// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "TrackpadController",
    platforms: [.macOS(.v13)],
    products: [
        .executable(
            name: "TrackpadController",
            targets: ["TrackpadController"]
        )
    ],
    dependencies: [
        .package(
            url: "https://github.com/mrkai77/Subsurface",
            branch: "main"
        )
    ],
    targets: [
        .executableTarget(
            name: "TrackpadController",
            dependencies: [
                .product(name: "Subsurface", package: "Subsurface")
            ]
        )
    ]
)
