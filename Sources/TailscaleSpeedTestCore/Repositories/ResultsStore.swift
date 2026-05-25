import Foundation

public protocol ResultsStore: Sendable {
    func listRuns() async throws -> [BenchmarkRun]
    func run(id: UUID) async throws -> BenchmarkRun? // periphery:ignore
    func saveRun(_ run: BenchmarkRun) async throws
    func deleteRun(id: UUID) async throws
}
