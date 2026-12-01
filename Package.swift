// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Macmonium",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "Macmonium", path: "Sources/Macmonium")
    ],
    swiftLanguageModes: [.v5]
)
