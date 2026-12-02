// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "UT61Viewer",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "UT61Viewer", path: "Sources/UT61Viewer"),
        .testTarget(name: "UT61ViewerTests", dependencies: ["UT61Viewer"], path: "Tests/UT61ViewerTests"),
    ],
    swiftLanguageModes: [.v5]
)
