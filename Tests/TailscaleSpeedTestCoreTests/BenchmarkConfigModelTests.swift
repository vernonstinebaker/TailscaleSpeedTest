import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@MainActor
@Test
func configModelRunsBatchBenchmarkAndSavesResult() async throws {
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Node 1",
        source: .imported(provider: "tailscale"),
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )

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
    let model = BenchmarkConfigModel(runner: runner, store: store)

    await model.runBatch(nodes: [node])

    #expect(model.isRunning == false)
    #expect(model.error == nil)
    #expect(model.currentBatch != nil)
    #expect(model.currentBatch?.runs.count == 1)
    #expect(model.currentBatch?.runs.first?.exitNodeID == node.id)
    #expect(model.currentBatch?.runs.first?.aggregate.averageDownloadMbps == 100)

    let saved = try await store.listBatches()
    #expect(saved.count == 1)
}

@Test
func batchRunnerExcludesMatchingTargetHostWithoutHardcodedHostname() async {
    let targetHostNode = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n-host"),
        displayName: "exit-host",
        tailscaleDeviceName: "benchmark.example.com",
        tailscaleIP: "100.64.0.1",
        source: .imported(provider: "tailscale"),
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    let other = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n-other"),
        displayName: "other",
        tailscaleIP: "100.64.0.2",
        source: .imported(provider: "tailscale"),
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    let config = BenchmarkConfiguration(
        targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
        sampleCount: 1,
        timeoutInterval: 30
    )
    let sample = BenchmarkSample(
        exitNodeID: other.id,
        targetIdentifier: "https://benchmark.example.com",
        startedAt: Date(timeIntervalSince1970: 100),
        endedAt: Date(timeIntervalSince1970: 101),
        latencyMilliseconds: 10,
        downloadMbps: 100,
        uploadMbps: 50,
        outcome: .success
    )
    let expectedRun = BenchmarkRun(
        exitNodeID: other.id,
        configuration: config,
        samples: [sample],
        verificationState: .unknown,
        createdAt: Date(timeIntervalSince1970: 100)
    )
    let runner = StubBenchmarkRunner(stubResult: .success(expectedRun))
    let batchRunner = BatchBenchmarkRunner(runner: runner)

    let batch = await batchRunner.runBatch(
        nodes: [targetHostNode, other],
        configuration: config,
        testServer: "benchmark.example.com"
    )

    #expect(batch.runs.count == 1)
    #expect(batch.runs.first?.exitNodeID == other.id)
}

@MainActor
@Test
func guidedBatchModelUsesConfiguredHostAndPersistsSingleBatch() async throws {
    let node1 = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Node One",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    let config = BenchmarkConfiguration(
        targetStrategy: .fixed(identifier: "https://bench.example.org"),
        sampleCount: 1,
        timeoutInterval: 15
    )
    let sample = BenchmarkSample(
        exitNodeID: node1.id,
        targetIdentifier: "https://bench.example.org",
        startedAt: Date(timeIntervalSince1970: 100),
        endedAt: Date(timeIntervalSince1970: 101),
        latencyMilliseconds: 20,
        downloadMbps: 200,
        uploadMbps: 90,
        outcome: .success
    )
    let expectedRun = BenchmarkRun(
        exitNodeID: node1.id,
        configuration: config,
        samples: [sample],
        verificationState: .unknown,
        createdAt: Date(timeIntervalSince1970: 100)
    )
    let store = InMemoryResultsStore()
    let model = GuidedBatchBenchmarkModel(
        nodes: [node1],
        runner: StubBenchmarkRunner(stubResult: .success(expectedRun)),
        store: store,
        configuration: config
    )

    model.start()
    await model.measureCurrentNode()
    model.nextNode()

    // Wait briefly if saveBatch happens synchronously/in-task
    try await Task.sleep(for: .milliseconds(50))

    guard case let .allComplete(batch) = model.step else {
        Issue.record("Expected allComplete step")
        return
    }
    #expect(batch.testServer == "bench.example.org")
    let savedBatches = try await store.listBatches()
    #expect(savedBatches.count == 1)
    #expect(savedBatches.first?.nodeNames["n1"] == "Node One")
}

@MainActor
@Test
func configModelClearResultResetsState() async {
    let runner = StubBenchmarkRunner(stubResult: .failure(BenchmarkRunnerError.invalidResponse))
    let store = InMemoryResultsStore()
    let model = BenchmarkConfigModel(runner: runner, store: store)

    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Node 1",
        source: .imported(provider: "tailscale"),
        createdAt: Date(),
        updatedAt: Date()
    )
    await model.runBatch(nodes: [node])
    #expect(model.currentBatch != nil)
    if let sample = model.currentBatch?.runs.first?.samples.first {
        if case .failure = sample.outcome {
            // expected
        } else {
            Issue.record("Expected failure outcome")
        }
    }

    model.clearResult()
    #expect(model.error == nil)
    #expect(model.currentBatch == nil)
}
