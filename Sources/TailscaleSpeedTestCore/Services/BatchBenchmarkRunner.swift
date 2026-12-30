import Foundation

public struct BatchBenchmarkRunner: Sendable {
    private let runner: BenchmarkRunner
    private let excludedHostnames: Set<String>

    public init(
        runner: BenchmarkRunner,
        excludedHostnames: Set<String> = []
    ) {
        self.runner = runner
        self.excludedHostnames = Set(excludedHostnames.map { $0.lowercased() })
    }

    public func runBatch(
        nodes: [ExitNode],
        configuration: BenchmarkConfiguration,
        testServer: String
    ) async -> BenchmarkBatch {
        let targetURL: URL? = {
            if case let .fixed(identifier) = configuration.targetStrategy {
                return URL(string: identifier)
            }
            return nil
        }()

        let eligibleNodes = nodes.filter { node in
            if excludedHostnames.contains(node.displayName.lowercased()) {
                return false
            }
            if let targetURL, BenchmarkTargetResolver.isNodeMatchingTargetHost(node, targetURL: targetURL) {
                return false
            }
            return true
        }

        var runs: [BenchmarkRun] = []
        for node in eligibleNodes {
            if Task.isCancelled { break }
            do {
                let run = try await runner.runBenchmark(
                    for: node.id,
                    configuration: configuration
                )
                runs.append(run)
            } catch is CancellationError {
                break
            } catch {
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
