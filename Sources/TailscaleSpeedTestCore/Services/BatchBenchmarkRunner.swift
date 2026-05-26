import Foundation

public struct BatchBenchmarkRunner: Sendable {
    private let runner: BenchmarkRunner
    private let excludedHostnames: Set<String>

    public init(
        runner: BenchmarkRunner,
        excludedHostnames: Set<String> = ["exit-node-1"]
    ) {
        self.runner = runner
        self.excludedHostnames = excludedHostnames
    }

    public func runBatch(
        nodes: [ExitNode],
        configuration: BenchmarkConfiguration,
        testServer: String
    ) async -> BenchmarkBatch {
        let eligibleNodes = nodes.filter { !excludedHostnames.contains($0.displayName.lowercased()) }

        var runs: [BenchmarkRun] = []
        for node in eligibleNodes {
            do {
                let run = try await runner.runBenchmark(
                    for: node.id,
                    configuration: configuration
                )
                runs.append(run)
            } catch {
                // Record a failed run so the user sees the node in results
                let failedSample = BenchmarkSample(
                    exitNodeID: node.id,
                    targetIdentifier: testServer,
                    startedAt: Date(),
                    endedAt: Date(),
                    latencyMilliseconds: nil,
                    downloadMbps: nil,
                    uploadMbps: nil,
                    outcome: .failure(reason: error.localizedDescription)
                )
                let failedRun = BenchmarkRun(
                    exitNodeID: node.id,
                    configuration: configuration,
                    samples: [failedSample],
                    verificationState: .unverified(reason: error.localizedDescription),
                    createdAt: Date()
                )
                runs.append(failedRun)
            }
        }

        let names = Dictionary(uniqueKeysWithValues: eligibleNodes.map { ($0.id.rawValue, $0.displayName) })

        return BenchmarkBatch(
            testServer: testServer,
            configuration: configuration,
            runs: runs,
            nodeNames: names
        )
    }
}
