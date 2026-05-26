import TailscaleSpeedTestCore
import XCTest

final class BenchmarkExporterTests: XCTestCase {
    private let now = Date()
    private let nodeID = ExitNodeIdentifier(rawValue: "test-node")

    func testExportBatchCSVHeaders() {
        let batch = BenchmarkBatch(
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
        XCTAssertTrue(csv.hasPrefix("Node,Download Mbps,Upload Mbps,Ping ms,Test Server,Date"))
    }

    func testExportBatchCSVIncludesDisplayName() {
        let batch = BenchmarkBatch(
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
        XCTAssertTrue(csv.contains("Friendly Name"))
        XCTAssertFalse(csv.contains(nodeID.rawValue))
    }

    func testExportBatchCSVIncludesMetrics() {
        let batch = BenchmarkBatch(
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
                ),
            ],
            nodeNames: ["node-1": "Node 1"]
        )

        let csv = BenchmarkExporter().exportBatchCSV(batch)
        let lines = csv.components(separatedBy: "\n")
        XCTAssertEqual(lines.count, 2)

        let dataLine = lines[1]
        let columns = dataLine.components(separatedBy: ",")
        XCTAssertEqual(columns.count, 6)
        XCTAssertEqual(columns[0], "Node 1")
        XCTAssertEqual(columns[1], "100.50")
        XCTAssertEqual(columns[2], "50.25")
        XCTAssertEqual(columns[3], "12.30")
        XCTAssertEqual(columns[4], "benchmark.example.com")
    }

    func testExportSummaryCSVHeaders() {
        let batch = BenchmarkBatch(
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
        XCTAssertTrue(csv.hasPrefix("Node,Avg Download Mbps,Download Range,Download CV %,Avg Upload Mbps,Avg Ping ms,Ping CV %"))
    }

    func testExportSummaryCSVUsesNodeNames() {
        let batch = BenchmarkBatch(
            testServer: "benchmark.example.com",
            configuration: BenchmarkConfiguration(
                targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
                sampleCount: 1,
                timeoutInterval: 30
            ),
            runs: [run(nodeID: nodeID, download: 100.0, upload: 50.0, latency: 10.0)],
            nodeNames: [nodeID.rawValue: "My Node"]
        )

        let aggregate = BenchmarkBatchAggregate(batch: batch)
        let csv = BenchmarkExporter().exportSummaryCSV(aggregate, nodeNames: [nodeID.rawValue: "My Node"])
        XCTAssertTrue(csv.contains("My Node"))
        XCTAssertFalse(csv.contains(nodeID.rawValue))
    }

    func testWriteBatchCSVCreatesFile() throws {
        let batch = BenchmarkBatch(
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
        let url = exporter.writeBatchCSV(batch)
        XCTAssertNotNil(url)
        XCTAssertTrue(try FileManager.default.fileExists(atPath: XCTUnwrap(url?.path)))
        XCTAssertEqual(url?.pathExtension, "csv")
    }

    func testWriteSummaryCSVCreatesFile() throws {
        let batch = BenchmarkBatch(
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
        let url = exporter.writeSummaryCSV(aggregate)
        XCTAssertNotNil(url)
        XCTAssertTrue(try FileManager.default.fileExists(atPath: XCTUnwrap(url?.path)))
        XCTAssertEqual(url?.pathExtension, "csv")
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
                ),
            ],
            verificationState: .verified,
            createdAt: now
        )
    }
}
