import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@Test
func stubRunnerReturnsPresetRun() async throws {
    let configuration = BenchmarkConfiguration(
        targetStrategy: .fixed(identifier: "https://example.com"),
        sampleCount: 3,
        timeoutInterval: 30
    )
    let expectedRun = BenchmarkRun(
        exitNodeID: ExitNodeIdentifier(rawValue: "test-node"),
        configuration: configuration,
        samples: [],
        verificationState: .unknown,
        createdAt: Date(timeIntervalSince1970: 100)
    )
    let runner = StubBenchmarkRunner(stubResult: .success(expectedRun))
    let run = try await runner.runBenchmark(
        for: ExitNodeIdentifier(rawValue: "test-node"),
        configuration: configuration
    )
    #expect(run.id == expectedRun.id)
    #expect(run.exitNodeID == expectedRun.exitNodeID)
    #expect(run.samples.isEmpty)
}

@Test
func stubRunnerThrowsPresetError() async {
    let configuration = BenchmarkConfiguration(
        targetStrategy: .fixed(identifier: "https://example.com"),
        sampleCount: 1,
        timeoutInterval: 30
    )
    let runner = StubBenchmarkRunner(stubResult: .failure(BenchmarkRunnerError.invalidResponse))
    await #expect(throws: BenchmarkRunnerError.invalidResponse) {
        try await runner.runBenchmark(
            for: ExitNodeIdentifier(rawValue: "test-node"),
            configuration: configuration
        )
    }
}

@Test
func stubRunnerPreservesSampleCount() async throws {
    let id = ExitNodeIdentifier(rawValue: "n1")
    let config = BenchmarkConfiguration(
        targetStrategy: .fixed(identifier: "https://example.com"),
        sampleCount: 3,
        timeoutInterval: 30
    )

    let sample1 = BenchmarkSample(
        exitNodeID: id,
        targetIdentifier: "https://example.com",
        startedAt: Date(timeIntervalSince1970: 100),
        endedAt: Date(timeIntervalSince1970: 101),
        latencyMilliseconds: 10,
        downloadMbps: 50,
        uploadMbps: 20,
        outcome: .success
    )
    let sample2 = BenchmarkSample(
        exitNodeID: id,
        targetIdentifier: "https://example.com",
        startedAt: Date(timeIntervalSince1970: 101),
        endedAt: Date(timeIntervalSince1970: 102),
        latencyMilliseconds: 11,
        downloadMbps: 51,
        uploadMbps: 21,
        outcome: .success
    )
    let sample3 = BenchmarkSample(
        exitNodeID: id,
        targetIdentifier: "https://example.com",
        startedAt: Date(timeIntervalSince1970: 102),
        endedAt: Date(timeIntervalSince1970: 103),
        latencyMilliseconds: 12,
        downloadMbps: 52,
        uploadMbps: 22,
        outcome: .success
    )

    let expectedRun = BenchmarkRun(
        exitNodeID: id,
        configuration: config,
        samples: [sample1, sample2, sample3],
        verificationState: .unknown,
        createdAt: Date(timeIntervalSince1970: 100)
    )
    let runner = StubBenchmarkRunner(stubResult: .success(expectedRun))
    let run = try await runner.runBenchmark(for: id, configuration: config)
    #expect(run.aggregate.averageDownloadMbps == 51)
    #expect(run.aggregate.averageUploadMbps == 21)
    #expect(run.aggregate.averageLatencyMs == 11)
}
