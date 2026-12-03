// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DockLatch",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "DockLatchCore",
            targets: ["DockLatchCore"]
        ),
        .executable(
            name: "DockLatch",
            targets: ["DockLatchApp"]
        )
    ],
    targets: [
        .target(
            name: "DockLatchCore",
            path: "Sources/DockLatchCore"
        ),
        .executableTarget(
            name: "DockLatchApp",
            dependencies: ["DockLatchCore"],
            path: "Sources/DockLatchApp",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("Carbon"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("ServiceManagement"),
                .linkedFramework("SwiftUI")
            ]
        ),
        .testTarget(
            name: "DockLatchCoreTests",
            dependencies: ["DockLatchCore"],
            path: "Tests/DockLatchCoreTests"
        )
    ]
)
