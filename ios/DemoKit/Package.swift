// swift-tools-version: 6.2
import PackageDescription

// Approachable concurrency: nonisolated async runs on the caller's actor, and conformances take their type's isolation.
let approachable: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
]

let package = Package(
    name: "DemoKit",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [.library(name: "DemoKit", targets: ["DemoKit"])],
    targets: [
        // What the app asks the demo, and what it gets back. Foundation only, nonisolated, so it tests with `swift test`.
        .target(name: "DemoKit", swiftSettings: approachable),
        .testTarget(name: "DemoKitTests", dependencies: ["DemoKit"], resources: [.copy("Fixtures")], swiftSettings: approachable),
    ]
)
