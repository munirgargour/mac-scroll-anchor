// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "MiddleScroll",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "MiddleScrollKit", path: "Sources/MiddleScrollKit"),
        .executableTarget(name: "MiddleScroll", dependencies: ["MiddleScrollKit"], path: "Sources/MiddleScroll"),
        .executableTarget(name: "msdebug", dependencies: ["MiddleScrollKit"], path: "Sources/msdebug"),
        // No Xcode on this Mac, so neither XCTest nor Swift Testing exists. `swift run selfcheck` is the test suite.
        .executableTarget(name: "selfcheck", dependencies: ["MiddleScrollKit"], path: "Sources/selfcheck"),
    ],
    swiftLanguageModes: [.v5]
)
