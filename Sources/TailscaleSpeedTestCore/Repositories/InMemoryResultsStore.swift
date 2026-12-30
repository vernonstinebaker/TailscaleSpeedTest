import Foundation

public final actor InMemoryResultsStore: ResultsStore {
    private var runs: [UUID: BenchmarkRun] = [:]
    private var batches: [UUID: BenchmarkBatch] = [:]

    public init(initialRuns: [BenchmarkRun] = [], initialBatches: [BenchmarkBatch] = []) {
        for run in initialRuns {
            runs[run.id] = run
        }
        for batch in initialBatches {
            batches[batch.id] = batch
        }
    }

    public func listRuns() async throws -> [BenchmarkRun] {
        runs.values.sorted { $0.createdAt > $1.createdAt }
    }

    public func run(id: UUID) async throws -> BenchmarkRun? {
        runs[id]
    }

    public func saveRun(_ run: BenchmarkRun) async throws {
        runs[run.id] = run
    }

    public func deleteRun(id: UUID) async throws {
        runs[id] = nil
    }

    public func listBatches() async throws -> [BenchmarkBatch] {
        batches.values.sorted { $0.createdAt > $1.createdAt }
    }

    public func batch(id: UUID) async throws -> BenchmarkBatch? {
        batches[id]
    }

    public func saveBatch(_ batch: BenchmarkBatch) async throws {
        batches[batch.id] = batch
    }

    public func deleteBatch(id: UUID) async throws {
        batches[id] = nil
    }
}
