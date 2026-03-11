// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "AAHelper",
    platforms: [
        .macOS(.v12),
        .iOS(.v15),
    ],
    products: [
        .library(
            name: "AAHelper",
            targets: ["AAHelper"]
        ),
    ],
    targets: [
        .target(
            name: "AAHelper",
            path: "AAHelper",
            exclude: ["AAHelper.docc"],
            sources: ["ArchiveHelper.swift"],
            publicHeadersPath: "."
        ),
        .testTarget(
            name: "AAHelperTests",
            dependencies: ["AAHelper"],
            path: "AAHelperTests"
        ),
    ]
)
