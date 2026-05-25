import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@MainActor
@Test
func configModelShowsErrorWhenNoNodeSelected() async {
    let runner = StubBenchmarkRunner(stubResult: .success(
        BenchmarkRun(
            exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
            configuration: .init(
                targetStrategy: .fixed(identifier: "https://example.com"),
                sampleCount: 1,
                timeoutInterval: 30
            ),
            samples: [],
            verificationState: .unknown,
            createdAt: Date(timeIntervalSince1970: 100)
        )
    ))
    let store = InMemoryResultsStore()
    let repo = InMemoryExitNodeRepository()
    let model = BenchmarkConfigModel(runner: runner, store: store, repository: repo)

    await model.runBenchmark()
    #expect(model.error == "No exit node selected")
    #expect(model.isRunning == false)
    #expect(model.result == nil)
}

@MainActor
@Test
func configModelRunsBenchmarkAndSavesResult() async throws {
    let repo = InMemoryExitNodeRepository()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Node 1",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(node)

    let sample = BenchmarkSample(
        exitNodeID: node.id,
        targetIdentifier: "https://benchmark.example.com",
        startedAt: Date(timeIntervalSince1970: 100),
        endedAt: Date(timeIntervalSince1970: 101),
        latencyMilliseconds: 10,
        downloadMbps: 100,
        uploadMbps: 50,
        outcome: .success
    )
    let expectedRun = BenchmarkRun(
        exitNodeID: node.id,
        configuration: .init(
            targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
            sampleCount: 1,
            timeoutInterval: 30
        ),
        samples: [sample],
        verificationState: .unknown,
        createdAt: Date(timeIntervalSince1970: 100)
    )
    let runner = StubBenchmarkRunner(stubResult: .success(expectedRun))
    let store = InMemoryResultsStore()
    let model = BenchmarkConfigModel(runner: runner, store: store, repository: repo)
    model.selectedNodeID = node.id

    await model.runBenchmark()

    #expect(model.isRunning == false)
    #expect(model.error == nil)
    #expect(model.result != nil)
    #expect(model.result?.exitNodeID == node.id)
    #expect(model.result?.aggregate.averageDownloadMbps == 100)

    let saved = try await store.listRuns()
    #expect(saved.count == 1)
}

@MainActor
@Test
func configModelClearResultResetsState() async {
    let runner = StubBenchmarkRunner(stubResult: .failure(BenchmarkRunnerError.invalidResponse))
    let store = InMemoryResultsStore()
    let repo = InMemoryExitNodeRepository()
    let model = BenchmarkConfigModel(runner: runner, store: store, repository: repo)

    model.selectedNodeID = ExitNodeIdentifier(rawValue: "n1")
    await model.runBenchmark()
    #expect(model.error != nil)

    model.clearResult()
    #expect(model.error == nil)
    #expect(model.result == nil)
}

@MainActor
@Test
func configModelHandlesRunnerError() async throws {
    let repo = InMemoryExitNodeRepository()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Node 1",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(node)

    let runner = StubBenchmarkRunner(stubResult: .failure(BenchmarkRunnerError.invalidResponse))
    let store = InMemoryResultsStore()
    let model = BenchmarkConfigModel(runner: runner, store: store, repository: repo)
    model.selectedNodeID = node.id

    await model.runBenchmark()

    #expect(model.isRunning == false)
    #expect(model.error != nil)
    #expect(model.result == nil)
}
