// swift-tools-version: 5.10

import PackageDescription

let package = Package(
    name: "GurbaniVerseShared",
    products: [
        .library(
            name: "VerseModelsCore",
            targets: ["VerseModelsCore"]
        )
    ],
    targets: [
        .target(
            name: "VerseModelsCore",
            path: "Shared"
        ),
        .testTarget(
            name: "VerseModelsCoreTests",
            dependencies: ["VerseModelsCore"]
        )
    ]
)
