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
    private let serverURLProvider: @MainActor () -> String

    public init(
        runner: BenchmarkRunner,
        store: ResultsStore,
        serverURLProvider: @escaping @MainActor () -> String = { UserDefaults.benchmarkServerURL }
    ) {
        self.runner = runner
        self.store = store
        self.serverURLProvider = serverURLProvider
    }

    public var currentServerURL: String {
        serverURLProvider()
    }

    public func runBatch(nodes: [ExitNode]) async {
        isRunning = true
        error = nil
        currentBatch = nil

        let serverURL = serverURLProvider()
        let configuration = BenchmarkConfiguration(
            targetStrategy: .fixed(identifier: serverURL),
            sampleCount: max(sampleCount, 1),
            timeoutInterval: max(timeout, 1)
        )

        let batchRunner = BatchBenchmarkRunner(runner: runner)
        let serverHost = UserDefaults.benchmarkHost(from: serverURL)
        let batch = await batchRunner.runBatch(
            nodes: nodes,
            configuration: configuration,
            testServer: serverHost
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

        let serverURL = serverURLProvider()
        let configuration = BenchmarkConfiguration(
            targetStrategy: .fixed(identifier: serverURL),
            sampleCount: max(sampleCount, 1),
            timeoutInterval: max(timeout, 1)
        )

        do {
            let run = try await runner.runBenchmark(for: node.id, configuration: configuration)
            let serverHost = UserDefaults.benchmarkHost(from: serverURL)
            let batch = BenchmarkBatch(
                testServer: serverHost,
                configuration: configuration,
                runs: [run],
                nodeNames: [node.id.rawValue: node.displayName]
            )
            try await store.saveBatch(batch)
            currentBatch = batch
        } catch is CancellationError {
            // Cancelled by caller; leave error empty.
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
