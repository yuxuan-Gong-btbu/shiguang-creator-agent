// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ShiGuang",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "ShiGuang", targets: ["ShiGuang"])],
    targets: [.executableTarget(name: "ShiGuang", path: "Sources")],
    swiftLanguageModes: [.v5]
)
