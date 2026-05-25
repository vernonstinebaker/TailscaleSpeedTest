@testable import TailscaleSpeedTest
import TailscaleSpeedTestCore
import XCTest

final class AppViewModelTests: XCTestCase {
    func testExitNodeListModelLoadsNodes() async throws {
        let repo = InMemoryExitNodeRepository()
        let model = ExitNodeListModel(repository: repo)

        let node = ExitNode(
            id: ExitNodeIdentifier(rawValue: "test-node"),
            displayName: "Test Node",
            source: .manual,
            createdAt: Date(),
            updatedAt: Date()
        )
        try await repo.saveNode(node)

        await model.loadNodes()
        XCTAssertEqual(model.nodes.count, 1)
        XCTAssertEqual(model.nodes[0].id.rawValue, "test-node")
        XCTAssertFalse(model.isLoading)
    }

    func testBenchmarkConfigModelShowsErrorWithoutNode() async {
        let runner = StubBenchmarkRunner(stubResult: .failure(BenchmarkRunnerError.invalidResponse))
        let store = InMemoryResultsStore()
        let repo = InMemoryExitNodeRepository()
        let model = await BenchmarkConfigModel(runner: runner, store: store, repository: repo)

        await model.runBenchmark()
        XCTAssertEqual(model.error, "No exit node selected")
        XCTAssertFalse(model.isRunning)
        XCTAssertNil(model.result)
    }

    func testResultsHistoryModelLoadsEmpty() async {
        let store = InMemoryResultsStore()
        let model = await ResultsHistoryModel(store: store)

        await model.loadRuns()
        XCTAssertTrue(model.runs.isEmpty)
        XCTAssertFalse(model.isLoading)
    }
}
