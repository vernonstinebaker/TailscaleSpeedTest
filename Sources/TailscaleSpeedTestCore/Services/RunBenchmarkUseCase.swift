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
        var resolvedNode: ExitNode? = try await repository.node(id: nodeID)
        
        if resolvedNode == nil {
            // Fallback: search by displayName or tailscaleDeviceName
            let nodes = try await repository.listNodes()
            resolvedNode = nodes.first(where: {
                $0.displayName.localizedCaseInsensitiveCompare(exitNodeIdentifier) == .orderedSame ||
                $0.tailscaleDeviceName?.localizedCaseInsensitiveCompare(exitNodeIdentifier) == .orderedSame
            })
        }
        
        guard let node = resolvedNode else {
            throw RunBenchmarkError.nodeNotFound
        }
        
        let configuration = BenchmarkConfiguration(
            targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
            sampleCount: max(sampleCount, 1),
            timeoutInterval: max(timeout, 1)
        )
        let run = try await runner.runBenchmark(for: node.id, configuration: configuration)
        try await store.saveRun(run)
        return run
    }
}

public enum RunBenchmarkError: Error, Sendable, Equatable {
    case nodeNotFound
}
