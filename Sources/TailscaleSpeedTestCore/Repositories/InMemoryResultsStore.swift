import Foundation

public final actor InMemoryResultsStore: ResultsStore {
    private var runs: [UUID: BenchmarkRun] = [:]

    public init() {}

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
}
