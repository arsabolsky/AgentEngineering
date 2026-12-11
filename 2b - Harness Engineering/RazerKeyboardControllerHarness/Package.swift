// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "RazerControl",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "RazerProtocol"),
        .testTarget(name: "RazerProtocolTests", dependencies: ["RazerProtocol"]),
    ]
)
