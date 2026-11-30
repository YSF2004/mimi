// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MimiCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "MimiCore", targets: ["MimiCore"]),
    ],
    targets: [
        .target(name: "MimiCore"),
        .testTarget(name: "MimiCoreTests", dependencies: ["MimiCore"]),
    ]
)
