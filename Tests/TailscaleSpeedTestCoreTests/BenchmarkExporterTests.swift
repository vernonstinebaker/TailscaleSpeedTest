import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@Suite("BenchmarkExporter")
struct BenchmarkExporterTests {
    private let now = Date(timeIntervalSince1970: 1_700_000_000)
    private let nodeID = ExitNodeIdentifier(rawValue: "test-node")

    @Test("Export batch CSV writes expected header row")
    func exportBatchCSVHeaders() {
        let batch = BenchmarkBatch(
            createdAt: now,
            testServer: "benchmark.example.com",
            configuration: BenchmarkConfiguration(
                targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
                sampleCount: 1,
                timeoutInterval: 30
            ),
            runs: [],
            nodeNames: [:]
        )

        let csv = BenchmarkExporter().exportBatchCSV(batch)
        #expect(csv.hasPrefix("Node,Download Mbps,Upload Mbps,Ping ms,Test Server,Date"))
    }

    @Test("Export batch CSV uses friendly display name")
    func exportBatchCSVIncludesDisplayName() {
        let batch = BenchmarkBatch(
            createdAt: now,
            testServer: "benchmark.example.com",
            configuration: BenchmarkConfiguration(
                targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
                sampleCount: 1,
                timeoutInterval: 30
            ),
            runs: [run(nodeID: nodeID)],
            nodeNames: [nodeID.rawValue: "Friendly Name"]
        )

        let csv = BenchmarkExporter().exportBatchCSV(batch)
        #expect(csv.contains("Friendly Name"))
        #expect(!csv.contains(nodeID.rawValue))
    }

    @Test("Export batch CSV includes formatted metrics and ISO8601 date")
    func exportBatchCSVIncludesMetrics() {
        let batch = BenchmarkBatch(
            createdAt: now,
            testServer: "benchmark.example.com",
            configuration: BenchmarkConfiguration(
                targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
                sampleCount: 1,
                timeoutInterval: 30
            ),
            runs: [
                run(
                    nodeID: ExitNodeIdentifier(rawValue: "node-1"),
                    download: 100.5,
                    upload: 50.25,
                    latency: 12.3
                )
            ],
            nodeNames: ["node-1": "Node 1"]
        )

        let csv = BenchmarkExporter().exportBatchCSV(batch)
        let lines = csv.components(separatedBy: "\n")
        #expect(lines.count == 2)

        let columns = lines[1].components(separatedBy: ",")
        #expect(columns.count == 6)
        #expect(columns[0] == "Node 1")
        #expect(columns[1] == "100.50")
        #expect(columns[2] == "50.25")
        #expect(columns[3] == "12.30")
        #expect(columns[4] == "benchmark.example.com")
        #expect(columns[5] == "2023-11-14T22:13:20Z")
    }

    @Test("Export batch CSV quotes fields containing commas, quotes, or newlines")
    func exportBatchCSVQuotesSpecialCharacters() {
        let batch = BenchmarkBatch(
            createdAt: now,
            testServer: "benchmark.example.com",
            configuration: BenchmarkConfiguration(
                targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
                sampleCount: 1,
                timeoutInterval: 30
            ),
            runs: [run(nodeID: nodeID)],
            nodeNames: [nodeID.rawValue: "NYC, \"East\"\nRack"]
        )

        let csv = BenchmarkExporter().exportBatchCSV(batch)
        #expect(csv.contains("\"NYC, \"\"East\"\"\nRack\""))
    }

    @Test("Export summary CSV writes expected header row")
    func exportSummaryCSVHeaders() {
        let batch = BenchmarkBatch(
            createdAt: now,
            testServer: "benchmark.example.com",
            configuration: BenchmarkConfiguration(
                targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
                sampleCount: 1,
                timeoutInterval: 30
            ),
            runs: [],
            nodeNames: [:]
        )

        let aggregate = BenchmarkBatchAggregate(batch: batch)
        let csv = BenchmarkExporter().exportSummaryCSV(aggregate)
        let expected = "Node,Avg Download Mbps,Download Range,Download CV %,Avg Upload Mbps,Avg Ping ms,Ping CV %"
        #expect(csv.hasPrefix(expected))
    }

    @Test("Export summary CSV uses friendly node names and quotes commas")
    func exportSummaryCSVUsesNodeNames() {
        let batch = BenchmarkBatch(
            createdAt: now,
            testServer: "benchmark.example.com",
            configuration: BenchmarkConfiguration(
                targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
                sampleCount: 1,
                timeoutInterval: 30
            ),
            runs: [run(nodeID: nodeID, download: 100.0, upload: 50.0, latency: 10.0)],
            nodeNames: [nodeID.rawValue: "West, Region 1"]
        )

        let aggregate = BenchmarkBatchAggregate(batch: batch)
        let csv = BenchmarkExporter().exportSummaryCSV(aggregate, nodeNames: [nodeID.rawValue: "West, Region 1"])
        #expect(csv.contains("\"West, Region 1\""))
        #expect(!csv.contains(nodeID.rawValue))
    }

    @Test("Write batch CSV creates readable CSV file")
    func writeBatchCSVCreatesFile() throws {
        let batch = BenchmarkBatch(
            createdAt: now,
            testServer: "benchmark.example.com",
            configuration: BenchmarkConfiguration(
                targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
                sampleCount: 1,
                timeoutInterval: 30
            ),
            runs: [],
            nodeNames: [:]
        )

        let exporter = BenchmarkExporter()
        let url = try #require(exporter.writeBatchCSV(batch))
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(FileManager.default.fileExists(atPath: url.path))
        #expect(url.pathExtension == "csv")
    }

    @Test("Write summary CSV creates readable CSV file")
    func writeSummaryCSVCreatesFile() throws {
        let batch = BenchmarkBatch(
            createdAt: now,
            testServer: "benchmark.example.com",
            configuration: BenchmarkConfiguration(
                targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
                sampleCount: 1,
                timeoutInterval: 30
            ),
            runs: [],
            nodeNames: [:]
        )

        let aggregate = BenchmarkBatchAggregate(batch: batch)
        let exporter = BenchmarkExporter()
        let url = try #require(exporter.writeSummaryCSV(aggregate))
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(FileManager.default.fileExists(atPath: url.path))
        #expect(url.pathExtension == "csv")
    }

    private func run(
        nodeID: ExitNodeIdentifier,
        download: Double = 100.0,
        upload: Double = 50.0,
        latency: Double = 10.0
    ) -> BenchmarkRun {
        let config = BenchmarkConfiguration(
            targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
            sampleCount: 1,
            timeoutInterval: 30
        )
        return BenchmarkRun(
            exitNodeID: nodeID,
            configuration: config,
            samples: [
                BenchmarkSample(
                    exitNodeID: nodeID,
                    targetIdentifier: "benchmark.example.com",
                    startedAt: now,
                    endedAt: now.addingTimeInterval(1),
                    latencyMilliseconds: latency,
                    downloadMbps: download,
                    uploadMbps: upload,
                    outcome: .success
                )
            ],
            verificationState: .verified,
            createdAt: now
        )
    }
}
