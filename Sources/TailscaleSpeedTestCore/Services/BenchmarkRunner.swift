import Foundation

public protocol BenchmarkRunner: Sendable {
    func runBenchmark(
        for exitNodeID: ExitNodeIdentifier,
        configuration: BenchmarkConfiguration
    ) async throws -> BenchmarkRun
}
