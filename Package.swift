// swift-tools-version:5.9
// Only for testing the planning logic with `swift test`. The app itself is built from project.yml.
import PackageDescription

let package = Package(
    name: "RadarCore",
    platforms: [.macOS(.v14), .iOS(.v17)],
    targets: [
        .target(name: "RadarCore", path: "Sources/Core"),
        .testTarget(name: "CoreTests", dependencies: ["RadarCore"], path: "Tests/CoreTests"),
    ]
)
