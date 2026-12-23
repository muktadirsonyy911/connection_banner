// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ConnectionBanner",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "ConnectionBanner", targets: ["ConnectionBanner"]),
    ],
    targets: [
        // Built from core/ by scripts/sync-binaries.sh.
        .binaryTarget(name: "ConnectionCore", path: "ios/Frameworks/ConnectionCore.xcframework"),
        .target(
            name: "ConnectionBanner",
            dependencies: ["ConnectionCore"],
            path: "ios/Sources/ConnectionBanner"
        ),
        .testTarget(
            name: "ConnectionBannerTests",
            dependencies: ["ConnectionBanner"],
            path: "ios/Tests/ConnectionBannerTests"
        ),
    ]
)
