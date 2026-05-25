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
    targets: [
        .target(
            name: "TailscaleSpeedTestCore"
        ),
        .executableTarget(
            name: "TailscaleSpeedTestBenchmarkService"
        ),
        .testTarget(
            name: "TailscaleSpeedTestCoreTests",
            dependencies: ["TailscaleSpeedTestCore"]
        ),
    ]
)
