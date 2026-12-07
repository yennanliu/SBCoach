// swift-tools-version: 5.10
import PackageDescription

// Platform-independent core: content, signal processing, analysis.
// No UIKit / CoreMotion here, so it builds and tests on macOS and Linux.
let package = Package(
    name: "SBCoachKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "SBCoachKit", targets: ["SBCoachKit"])],
    targets: [
        .target(name: "SBCoachKit", resources: [.process("Resources")]),
        .testTarget(name: "SBCoachKitTests", dependencies: ["SBCoachKit"]),
    ]
)
