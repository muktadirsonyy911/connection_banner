// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "connection_banner",
    platforms: [.iOS("15.0")],
    products: [
        .library(name: "connection-banner", targets: ["connection_banner"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .binaryTarget(name: "ConnectionCore", path: "Frameworks/ConnectionCore.xcframework"),
        .target(
            name: "connection_banner",
            dependencies: [
                "ConnectionCore",
                .product(name: "FlutterFramework", package: "FlutterFramework"),
            ]
        ),
    ]
)
