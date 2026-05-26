import Foundation

@MainActor
@Observable
public class GuidedBatchBenchmarkModel {
    public enum Step: Equatable {
        case idle
        case prompt(node: ExitNode, nodeIndex: Int, totalNodes: Int)
        case measuring(node: ExitNode)
        case nodeComplete(node: ExitNode, run: BenchmarkRun)
        case allComplete(batch: BenchmarkBatch)
        case error(node: ExitNode, message: String)
    }

    public var step: Step = .idle
    public var isMeasuring = false

    private let nodes: [ExitNode]
    private let runner: BenchmarkRunner
    private let store: ResultsStore
    private let configuration: BenchmarkConfiguration
    private var nodeIndex = 0
    private var results: [BenchmarkRun] = []

    public init(
        nodes: [ExitNode],
        runner: BenchmarkRunner,
        store: ResultsStore,
        configuration: BenchmarkConfiguration
    ) {
        self.nodes = nodes
        self.runner = runner
        self.store = store
        self.configuration = configuration
    }

    public func start() {
        nodeIndex = 0
        results = []
        advance()
    }

    public func measureCurrentNode() async {
        guard case let .prompt(node, _, _) = step else { return }
        isMeasuring = true
        step = .measuring(node: node)

        do {
            let run = try await runner.runBenchmark(for: node.id, configuration: configuration)
            try await store.saveRun(run)
            results.append(run)
            step = .nodeComplete(node: node, run: run)
        } catch {
            step = .error(node: node, message: error.localizedDescription)
        }

        isMeasuring = false
    }

    public func nextNode() {
        guard case .nodeComplete = step else { return }
        nodeIndex += 1
        advance()
    }

    public func skipNode() {
        guard case .prompt = step else { return }
        nodeIndex += 1
        advance()
    }

    private func advance() {
        if nodeIndex < nodes.count {
            step = .prompt(
                node: nodes[nodeIndex],
                nodeIndex: nodeIndex + 1,
                totalNodes: nodes.count
            )
        } else {
            let names = Dictionary(
                uniqueKeysWithValues: nodes.map { ($0.id.rawValue, $0.displayName) }
            )
            let batch = BenchmarkBatch(
                testServer: "benchmark.example.com",
                configuration: configuration,
                runs: results,
                nodeNames: names
            )
            step = .allComplete(batch: batch)
        }
    }
}
