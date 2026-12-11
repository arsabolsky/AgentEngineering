// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "RazerPink",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "RazerPink", targets: ["RazerPink"])
    ],
    targets: [
        .executableTarget(
            name: "RazerPink",
            linkerSettings: [.linkedFramework("IOKit")]
        ),
        .testTarget(name: "RazerPinkTests", dependencies: ["RazerPink"])
    ]
)
