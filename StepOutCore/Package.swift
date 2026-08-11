// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "StepOutCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "StepOutCore", targets: ["StepOutCore"])
    ],
    targets: [
        .target(name: "StepOutCore"),
        .testTarget(
            name: "StepOutCoreTests",
            dependencies: ["StepOutCore"]
        )
    ]
)
