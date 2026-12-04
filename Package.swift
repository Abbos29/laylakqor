// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Laylakqor",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "Laylakqor", path: "Sources/Laylakqor"),
        .testTarget(name: "LaylakqorTests", dependencies: ["Laylakqor"], path: "Tests/LaylakqorTests"),
    ]
)
