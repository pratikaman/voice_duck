// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "VoiceDuck",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "VoiceDuck", targets: ["VoiceDuck"])
    ],
    dependencies: [
        .package(url: "https://github.com/orchetect/SettingsAccess", from: "2.1.0"),
        .package(url: "https://github.com/InerziaSoft/ISSoundAdditions", from: "2.0.1"),
        .package(url: "https://github.com/FluidInference/FluidAudio.git", from: "0.12.0")
    ],
    targets: [
        .executableTarget(
            name: "VoiceDuck",
            dependencies: [
                "SettingsAccess",
                "ISSoundAdditions",
                .product(name: "FluidAudio", package: "FluidAudio")
            ],
            path: "Sources/VoiceDuck",
            exclude: ["Info.plist"]
        )
    ]
)
