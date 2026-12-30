import Foundation
import OSLog

public final actor JSONFileResultsStore: ResultsStore {
    private var runs: [UUID: BenchmarkRun] = [:]
    private var batches: [UUID: BenchmarkBatch] = [:]
    private let url: URL
    private let batchURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let logger: Logger

    public init(url: URL) throws {
        self.url = url
        batchURL = url.deletingLastPathComponent().appendingPathComponent("benchmark-batches.json")
        encoder = JSONEncoder()
        decoder = JSONDecoder()
        logger = Logger(subsystem: "com.tailscale-speed-test", category: "json-file-results-store")
        if FileManager.default.fileExists(atPath: url.path) {
            do {
                let data = try Data(contentsOf: url)
                let items = try decoder.decode([BenchmarkRun].self, from: data)
                for run in items {
                    runs[run.id] = run
                }
            } catch {
                logger
                    .warning(
                        "Failed to decode benchmark runs from \(url.lastPathComponent): \(error.localizedDescription). Starting empty."
                    )
            }
        }
        if FileManager.default.fileExists(atPath: batchURL.path) {
            do {
                let data = try Data(contentsOf: batchURL)
                let items = try decoder.decode([BenchmarkBatch].self, from: data)
                for batch in items {
                    batches[batch.id] = batch
                }
            } catch {
                logger.warning("Failed to decode benchmark batches: \(error.localizedDescription). Starting empty.")
            }
        }
    }

    private func saveRuns() throws {
        let items = Array(runs.values)
        let data = try encoder.encode(items)
        try data.write(to: url, options: .atomic)
    }

    private func saveBatches() throws {
        let items = Array(batches.values)
        let data = try encoder.encode(items)
        try data.write(to: batchURL, options: .atomic)
    }

    public func listRuns() async throws -> [BenchmarkRun] {
        runs.values.sorted { $0.createdAt > $1.createdAt }
    }

    public func run(id: UUID) async throws -> BenchmarkRun? {
        runs[id]
    }

    public func saveRun(_ run: BenchmarkRun) async throws {
        runs[run.id] = run
        try saveRuns()
    }

    public func deleteRun(id: UUID) async throws {
        runs[id] = nil
        try saveRuns()
    }

    public func listBatches() async throws -> [BenchmarkBatch] {
        batches.values.sorted { $0.createdAt > $1.createdAt }
    }

    public func batch(id: UUID) async throws -> BenchmarkBatch? {
        batches[id]
    }

    public func saveBatch(_ batch: BenchmarkBatch) async throws {
        batches[batch.id] = batch
        try saveBatches()
    }

    public func deleteBatch(id: UUID) async throws {
        batches[id] = nil
        try saveBatches()
    }
}
