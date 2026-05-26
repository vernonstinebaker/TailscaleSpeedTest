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

@MainActor
@Test
func configModelExcludesVx1FromBatch() async throws {
    let exit-node-1 = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n-exit-node-1"),
        displayName: "exit-node-1",
        source: .imported(provider: "tailscale"),
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    let other = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n-other"),
        displayName: "other",
        source: .imported(provider: "tailscale"),
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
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

    await model.runBatch(nodes: [exit-node-1, other])

    #expect(model.currentBatch?.runs.count == 1)
    #expect(model.currentBatch?.runs.first?.exitNodeID == other.id)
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
    // Batch runner catches errors into failed runs; model.error stays nil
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
