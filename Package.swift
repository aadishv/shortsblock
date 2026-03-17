// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "shortsblock",
    platforms: [
        .macOS(.v13),
    ],
    products: [
        .executable(name: "shortsblock", targets: ["ShortsBlockCLI"]),
        .executable(name: "shortsblockd", targets: ["ShortsBlockDaemon"]),
    ],
    targets: [
        .target(name: "ShortsBlockCore"),
        .executableTarget(
            name: "ShortsBlockCLI",
            dependencies: ["ShortsBlockCore"]
        ),
        .executableTarget(
            name: "ShortsBlockDaemon",
            dependencies: ["ShortsBlockCore"]
        ),
    ]
)
