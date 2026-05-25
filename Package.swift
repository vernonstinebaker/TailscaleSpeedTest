// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TailscaleSpeedTest",
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
    ],
    products: [
        .library(
            name: "TailscaleSpeedTestCore",
            targets: ["TailscaleSpeedTestCore"]
        ),
        .executable(
            name: "TailscaleSpeedTestBenchmarkService",
            targets: ["TailscaleSpeedTestBenchmarkService"]
        ),
    ],
    dependencies: [
        .package(
            url: "https://github.com/hummingbird-project/hummingbird.git",
            from: "2.0.0"
        ),
    ],
    targets: [
        .target(
            name: "TailscaleSpeedTestCore"
        ),
        .executableTarget(
            name: "TailscaleSpeedTestBenchmarkService",
            dependencies: [
                .product(name: "Hummingbird", package: "hummingbird"),
            ]
        ),
        .testTarget(
            name: "TailscaleSpeedTestCoreTests",
            dependencies: ["TailscaleSpeedTestCore"]
        ),
    ]
)
