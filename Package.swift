// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VoiceToTextMac",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "VoiceToTextMac", targets: ["VoiceToTextMac"])
    ],
    dependencies: [
        .package(url: "https://github.com/argmaxinc/WhisperKit", from: "0.13.0")
    ],
    targets: [
        .executableTarget(
            name: "VoiceToTextMac",
            dependencies: [
                .product(name: "WhisperKit", package: "WhisperKit")
            ],
            path: "Sources/VoiceToTextMac",
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        )
    ]
)
