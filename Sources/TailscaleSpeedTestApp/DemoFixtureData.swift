import Foundation
import TailscaleSpeedTestCore

/// Synthetic golden fixtures strictly for explicit `--demo-fixtures` launch mode.
/// Contains zero real hostnames, private tailnet names, or user credentials.
enum DemoFixtureData {
    private struct SampleMetric {
        let download: Double
        let upload: Double
        let latency: Double
    }

    static let launchArgument = "--demo-fixtures"
    static let demoServerURL = "https://benchmark.example.com"

    private static let demoNames = [
        "nDemoNorth01": "exit-north-1",
        "nDemoEast02": "exit-east-2",
        "nDemoWest03": "exit-west-3"
    ]

    static var isEnabled: Bool {
        ProcessInfo.processInfo.arguments.contains(launchArgument)
    }

    static func makeNodes() -> [ExitNode] {
        let baseDate = Date(timeIntervalSince1970: 1_766_900_000)
        return [
            ExitNode(
                id: ExitNodeIdentifier(rawValue: "nDemoNorth01"),
                displayName: "exit-north-1",
                tailscaleDeviceName: "exit-north-1.example.ts.net",
                tailscaleIP: "100.64.10.11",
                region: "North",
                note: "Primary fiber exit",
                source: .imported(provider: "tailscale"),
                capability: ExitNodeCapability(isExitNode: true, isSubnetRouter: false),
                createdAt: baseDate,
                updatedAt: baseDate
            ),
            ExitNode(
                id: ExitNodeIdentifier(rawValue: "nDemoEast02"),
                displayName: "exit-east-2",
                tailscaleDeviceName: "exit-east-2.example.ts.net",
                tailscaleIP: "100.64.10.22",
                region: "East",
                note: "Low-latency peer",
                source: .imported(provider: "tailscale"),
                capability: ExitNodeCapability(isExitNode: true, isSubnetRouter: true),
                createdAt: baseDate,
                updatedAt: baseDate
            ),
            ExitNode(
                id: ExitNodeIdentifier(rawValue: "nDemoWest03"),
                displayName: "exit-west-3",
                tailscaleDeviceName: "exit-west-3.example.ts.net",
                tailscaleIP: "100.64.10.33",
                region: "West",
                note: "Backup gateway",
                source: .manual,
                capability: ExitNodeCapability(isExitNode: true, isSubnetRouter: false),
                createdAt: baseDate,
                updatedAt: baseDate
            )
        ]
    }

    static func makeBatches() -> [BenchmarkBatch] {
        let now = Date(timeIntervalSince1970: 1_767_060_000)
        let config = BenchmarkConfiguration(
            targetStrategy: .fixed(identifier: demoServerURL),
            sampleCount: 3,
            timeoutInterval: 30
        )
        return [
            makeLatestBatch(now: now, config: config),
            makeEarlierBatch(date: now.addingTimeInterval(-86400), config: config)
        ]
    }

    private static func makeLatestBatch(now: Date, config: BenchmarkConfiguration) -> BenchmarkBatch {
        let runs = [
            makeRun(
                nodeID: "nDemoNorth01",
                config: config,
                createdAt: now,
                metrics: [
                    .init(download: 312.4, upload: 148.2, latency: 24.1),
                    .init(download: 328.9, upload: 152.7, latency: 22.8),
                    .init(download: 305.1, upload: 145.6, latency: 26.4)
                ]
            ),
            makeRun(
                nodeID: "nDemoEast02",
                config: config,
                createdAt: now.addingTimeInterval(-300),
                metrics: [
                    .init(download: 246.8, upload: 118.4, latency: 38.6),
                    .init(download: 259.2, upload: 121.0, latency: 35.9),
                    .init(download: 241.5, upload: 114.2, latency: 41.2)
                ]
            ),
            makeRun(
                nodeID: "nDemoWest03",
                config: config,
                createdAt: now.addingTimeInterval(-600),
                metrics: [
                    .init(download: 188.6, upload: 86.5, latency: 58.3),
                    .init(download: 195.2, upload: 89.1, latency: 55.0),
                    .init(download: 179.4, upload: 83.8, latency: 62.7)
                ]
            )
        ]
        return BenchmarkBatch(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111111") ?? UUID(),
            createdAt: now,
            testServer: "benchmark.example.com",
            configuration: config,
            runs: runs,
            nodeNames: demoNames
        )
    }

    private static func makeEarlierBatch(date: Date, config: BenchmarkConfiguration) -> BenchmarkBatch {
        let runs = [
            makeRun(
                nodeID: "nDemoNorth01",
                config: config,
                createdAt: date,
                metrics: [
                    .init(download: 298.0, upload: 141.0, latency: 26.2),
                    .init(download: 304.5, upload: 144.3, latency: 25.0),
                    .init(download: 291.7, upload: 138.9, latency: 27.8)
                ]
            ),
            makeRun(
                nodeID: "nDemoEast02",
                config: config,
                createdAt: date.addingTimeInterval(-300),
                metrics: [
                    .init(download: 234.1, upload: 112.6, latency: 40.4),
                    .init(download: 242.8, upload: 116.2, latency: 39.1),
                    .init(download: 229.0, upload: 109.4, latency: 42.5)
                ]
            )
        ]
        return BenchmarkBatch(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222222") ?? UUID(),
            createdAt: date,
            testServer: "benchmark.example.com",
            configuration: config,
            runs: runs,
            nodeNames: demoNames
        )
    }

    private static func makeRun(
        nodeID: String,
        config: BenchmarkConfiguration,
        createdAt: Date,
        metrics: [SampleMetric]
    ) -> BenchmarkRun {
        let id = ExitNodeIdentifier(rawValue: nodeID)
        let samples = metrics.enumerated().map { index, value in
            let start = createdAt.addingTimeInterval(Double(index) * 12)
            return BenchmarkSample(
                exitNodeID: id,
                targetIdentifier: demoServerURL,
                startedAt: start,
                endedAt: start.addingTimeInterval(9.4),
                latencyMilliseconds: value.latency,
                downloadMbps: value.download,
                uploadMbps: value.upload,
                outcome: .success
            )
        }
        return BenchmarkRun(
            exitNodeID: id,
            configuration: config,
            samples: samples,
            verificationState: .verified,
            createdAt: createdAt
        )
    }
}
