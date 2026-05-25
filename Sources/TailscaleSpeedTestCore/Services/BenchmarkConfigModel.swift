import Foundation

@MainActor
@Observable
public class BenchmarkConfigModel {
    public var selectedNodeID: ExitNodeIdentifier?
    public var sampleCount = 3
    public var timeout: TimeInterval = 30
    public var isRunning = false
    public var result: BenchmarkRun?
    public var error: String?

    private let runner: BenchmarkRunner
    private let store: ResultsStore
    private let repository: ExitNodeRepository

    public init(
        runner: BenchmarkRunner,
        store: ResultsStore,
        repository: ExitNodeRepository
    ) {
        self.runner = runner
        self.store = store
        self.repository = repository
    }

    public func runBenchmark() async {
        guard let nodeID = selectedNodeID else {
            error = "No exit node selected"
            return
        }
        isRunning = true
        error = nil
        result = nil

        let configuration = BenchmarkConfiguration(
            targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
            sampleCount: max(sampleCount, 1),
            timeoutInterval: max(timeout, 1)
        )

        do {
            let run = try await runner.runBenchmark(
                for: nodeID,
                configuration: configuration
            )
            try await store.saveRun(run)
            result = run
        } catch {
            self.error = error.localizedDescription
        }
        isRunning = false
    }

    public func clearResult() {
        result = nil
        error = nil
    }
}
