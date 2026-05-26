import Foundation

@MainActor
@Observable
public class BenchmarkConfigModel {
    public var sampleCount = 3
    public var timeout: TimeInterval = 30
    public var isRunning = false
    public var currentBatch: BenchmarkBatch?
    public var error: String?

    private let runner: BenchmarkRunner
    private let store: ResultsStore

    public init(
        runner: BenchmarkRunner,
        store: ResultsStore
    ) {
        self.runner = runner
        self.store = store
    }

    public func runBatch(nodes: [ExitNode]) async {
        isRunning = true
        error = nil
        currentBatch = nil

        let configuration = BenchmarkConfiguration(
            targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
            sampleCount: max(sampleCount, 1),
            timeoutInterval: max(timeout, 1)
        )

        let batchRunner = BatchBenchmarkRunner(runner: runner)
        let batch = await batchRunner.runBatch(
            nodes: nodes,
            configuration: configuration,
            testServer: "benchmark.example.com"
        )

        do {
            try await store.saveBatch(batch)
            currentBatch = batch
        } catch {
            self.error = error.localizedDescription
        }
        isRunning = false
    }

    public func runSingle(node: ExitNode) async {
        isRunning = true
        error = nil
        currentBatch = nil

        let configuration = BenchmarkConfiguration(
            targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
            sampleCount: max(sampleCount, 1),
            timeoutInterval: max(timeout, 1)
        )

        do {
            let run = try await runner.runBenchmark(for: node.id, configuration: configuration)
            let batch = BenchmarkBatch(
                testServer: "benchmark.example.com",
                configuration: configuration,
                runs: [run],
                nodeNames: [node.id.rawValue: node.displayName]
            )
            try await store.saveBatch(batch)
            currentBatch = batch
        } catch {
            self.error = error.localizedDescription
        }
        isRunning = false
    }

    public func clearResult() {
        currentBatch = nil
        error = nil
    }
}
