// swift-tools-version: 6.0
import PackageDescription

// Platform-independent core: content, signal processing, analysis.
// No UIKit / CoreMotion here, so it builds and tests on macOS and Linux.
let package = Package(
    name: "SBCoachKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "SBCoachKit", targets: ["SBCoachKit"]),
        .executable(name: "sbcoach-analyze", targets: ["sbcoach-analyze"]),
    ],
    targets: [
        .target(name: "SBCoachKit", resources: [.process("Resources")]),
        // Scores a recorded CSV from the command line, for tuning BoardProfiles.json.
        .executableTarget(name: "sbcoach-analyze", dependencies: ["SBCoachKit"]),
        .testTarget(name: "SBCoachKitTests", dependencies: ["SBCoachKit"]),
    ],
    // Swift 6 tools (for Swift Testing), Swift 5 language mode (the app target uses Swift 5 too).
    swiftLanguageModes: [.v5]
)
