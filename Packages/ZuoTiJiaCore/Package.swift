// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ZuoTiJiaCore",
    defaultLocalization: "zh-Hans",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "ZuoTiJiaCore", targets: ["ZuoTiJiaCore"])
    ],
    targets: [
        .target(
            name: "ZuoTiJiaCore",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "ZuoTiJiaCoreTests",
            dependencies: ["ZuoTiJiaCore"]
        )
    ]
)
