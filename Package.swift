// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Doubles",
    platforms: [.iOS(.v17), .macOS(.v14)],
    targets: [
        .target(name: "Doubles", path: "Doubles/Core"),
        .testTarget(name: "DoublesTests", dependencies: ["Doubles"], path: "Tests")
    ]
)
