@testable import TailscaleSpeedTest
import TailscaleSpeedTestCore
import XCTest

@MainActor
final class AppViewModelTests: XCTestCase {
    func testExitNodeListModelLoadsNodes() async throws {
        let repo = InMemoryExitNodeRepository()
        let model = ExitNodeListModel(repository: repo)

        let node = ExitNode(
            id: ExitNodeIdentifier(rawValue: "test-node"),
            displayName: "Test Node",
            source: .imported(provider: "tailscale"),
            createdAt: Date(),
            updatedAt: Date()
        )
        try await repo.saveNode(node)

        await model.loadNodes()
        XCTAssertEqual(model.nodes.count, 1)
        XCTAssertEqual(model.nodes[0].id.rawValue, "test-node")
        XCTAssertFalse(model.isLoading)
    }

    func testBenchmarkConfigModelRunsBatch() async {
        let runner = StubBenchmarkRunner(stubResult: .failure(BenchmarkRunnerError.invalidResponse))
        let store = InMemoryResultsStore()
        let model = await BenchmarkConfigModel(runner: runner, store: store)

        let node = ExitNode(
            id: ExitNodeIdentifier(rawValue: "n1"),
            displayName: "Node 1",
            source: .imported(provider: "tailscale"),
            createdAt: Date(),
            updatedAt: Date()
        )
        await model.runBatch(nodes: [node])
        XCTAssertFalse(model.isRunning)
        XCTAssertNotNil(model.currentBatch)
    }

    func testResultsHistoryModelLoadsEmpty() async {
        let store = InMemoryResultsStore()
        let model = await ResultsHistoryModel(store: store)

        await model.loadBatches()
        XCTAssertTrue(model.batches.isEmpty)
        XCTAssertFalse(model.isLoading)
    }
}
