// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "ShiroBar",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "ShiroCore",
            targets: ["ShiroCore"]
        ),
        .executable(
            name: "ShiroBar",
            targets: ["ShiroBarApp"]
        ),
        .executable(
            name: "ShiroIconGen",
            targets: ["ShiroIconGen"]
        )
    ],
    targets: [
        .target(
            name: "ShiroCore"
        ),
        .executableTarget(
            name: "ShiroBarApp",
            dependencies: ["ShiroCore"]
        ),
        .executableTarget(
            name: "ShiroIconGen",
            dependencies: ["ShiroCore"]
        ),
        .testTarget(
            name: "ShiroCoreTests",
            dependencies: ["ShiroCore"]
        )
    ]
)
