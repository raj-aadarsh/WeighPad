// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WeighPad",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "WeighPad", path: "Sources/WeighPad")
    ],
    swiftLanguageModes: [.v5]
)
