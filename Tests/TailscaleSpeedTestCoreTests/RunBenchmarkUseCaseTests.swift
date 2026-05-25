import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@Test
func useCaseThrowsWhenNodeNotFound() async {
    let repo = InMemoryExitNodeRepository()
    let runner = StubBenchmarkRunner(stubResult: .success(
        BenchmarkRun(
            exitNodeID: ExitNodeIdentifier(rawValue: "nonexistent"),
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
    let useCase = RunBenchmarkUseCase(repository: repo, runner: runner, store: store)

    await #expect(throws: RunBenchmarkError.nodeNotFound) {
        try await useCase.execute(
            exitNodeIdentifier: "nonexistent",
            sampleCount: 3,
            timeout: 30
        )
    }
}

@Test
func useCaseRunsBenchmarkAndSavesResult() async throws {
    let repo = InMemoryExitNodeRepository()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "test-node"),
        displayName: "Test Node",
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
        latencyMilliseconds: 15,
        downloadMbps: 50,
        uploadMbps: 25,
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
    let useCase = RunBenchmarkUseCase(repository: repo, runner: runner, store: store)

    let run = try await useCase.execute(
        exitNodeIdentifier: "test-node",
        sampleCount: 1,
        timeout: 30
    )

    #expect(run.exitNodeID == node.id)
    #expect(run.aggregate.sampleCount == 1)
    #expect(run.aggregate.averageLatencyMs == 15)
    #expect(run.aggregate.averageDownloadMbps == 50)
    #expect(run.aggregate.averageUploadMbps == 25)

    let savedRuns = try await store.listRuns()
    #expect(savedRuns.count == 1)
    #expect(savedRuns[0].id == run.id)
}

@Test
func useCaseEnforcesMinimumSampleCount() async throws {
    let repo = InMemoryExitNodeRepository()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Node",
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
    let useCase = RunBenchmarkUseCase(repository: repo, runner: runner, store: store)

    let run = try await useCase.execute(
        exitNodeIdentifier: "n1",
        sampleCount: 0,
        timeout: 0
    )

    #expect(run.samples.count == 1)
    #expect(run.configuration.timeoutInterval >= 1)
}

@Test
func useCasePropagatesRunnerError() async {
    let repo = InMemoryExitNodeRepository()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Node",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try? await repo.saveNode(node)

    let runner = StubBenchmarkRunner(stubResult: .failure(BenchmarkRunnerError.invalidResponse))
    let store = InMemoryResultsStore()
    let useCase = RunBenchmarkUseCase(repository: repo, runner: runner, store: store)

    await #expect(throws: BenchmarkRunnerError.invalidResponse) {
        try await useCase.execute(
            exitNodeIdentifier: "n1",
            sampleCount: 1,
            timeout: 30
        )
    }
}
