// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "MacPulse",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(
            name: "MacPulseCore",
            targets: ["MacPulseCore"]
        ),
        .executable(
            name: "MacPulse",
            targets: ["MacPulse"]
        )
    ],
    targets: [
        .target(
            name: "MacPulseCore",
            swiftSettings: [
                .swiftLanguageMode(.v6)
            ]
        ),
        .executableTarget(
            name: "MacPulse",
            dependencies: ["MacPulseCore"],
            swiftSettings: [
                .swiftLanguageMode(.v6)
            ]
        ),
        .testTarget(
            name: "MacPulseTests",
            dependencies: ["MacPulseCore"],
            swiftSettings: [
                .swiftLanguageMode(.v6)
            ]
        )
    ]
)
