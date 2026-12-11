// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "RazerControl",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "RazerKit", targets: ["RazerKit"]),
    ],
    targets: [
        .target(name: "RazerProtocol"),
        .target(name: "RazerKit", dependencies: ["RazerProtocol"]),
        .testTarget(name: "RazerProtocolTests", dependencies: ["RazerProtocol"]),
        .testTarget(name: "RazerKitTests", dependencies: ["RazerKit", "RazerProtocol"]),
    ]
)
