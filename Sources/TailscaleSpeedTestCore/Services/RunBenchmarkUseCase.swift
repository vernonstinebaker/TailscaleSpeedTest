import Foundation

public struct RunBenchmarkUseCase: Sendable {
    private let repository: ExitNodeRepository
    private let runner: BenchmarkRunner
    private let store: ResultsStore

    public init(
        repository: ExitNodeRepository,
        runner: BenchmarkRunner,
        store: ResultsStore
    ) {
        self.repository = repository
        self.runner = runner
        self.store = store
    }

    public func execute(
        exitNodeIdentifier: String,
        sampleCount: Int,
        timeout: TimeInterval
    ) async throws -> BenchmarkRun {
        let nodeID = ExitNodeIdentifier(rawValue: exitNodeIdentifier)
        guard try await repository.node(id: nodeID) != nil else {
            throw RunBenchmarkError.nodeNotFound
        }
        let configuration = BenchmarkConfiguration(
            targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
            sampleCount: max(sampleCount, 1),
            timeoutInterval: max(timeout, 1)
        )
        let run = try await runner.runBenchmark(for: nodeID, configuration: configuration)
        try await store.saveRun(run)
        return run
    }
}

public enum RunBenchmarkError: Error, Sendable, Equatable {
    case nodeNotFound
}
