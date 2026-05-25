import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@Test
func benchmarkRunCodableRoundTripPreservesFields() throws {
    let startedAt = Date(timeIntervalSince1970: 1_717_171_700)
    let endedAt = Date(timeIntervalSince1970: 1_717_171_760)
    let configuration = BenchmarkConfiguration(
        targetStrategy: .fixed(identifier: "fixed-target-1"),
        sampleCount: 1,
        timeoutInterval: 30
    )
    let sample = BenchmarkSample(
        exitNodeID: ExitNodeIdentifier(rawValue: "node-1"),
        targetIdentifier: "fixed-target-1",
        startedAt: startedAt,
        endedAt: endedAt,
        latencyMilliseconds: 30,
        downloadMbps: 100,
        uploadMbps: 25,
        outcome: .success
    )
    let run = BenchmarkRun(
        exitNodeID: ExitNodeIdentifier(rawValue: "node-1"),
        configuration: configuration,
        samples: [sample],
        verificationState: .verified,
        createdAt: endedAt
    )

    let data = try JSONEncoder().encode(run)
    let decoded = try JSONDecoder().decode(BenchmarkRun.self, from: data)
    #expect(decoded == run)
}

@Test
func benchmarkRunAggregateComputedFromSamples() {
    let sample = BenchmarkSample(
        exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
        targetIdentifier: "t1",
        startedAt: Date(timeIntervalSince1970: 100),
        endedAt: Date(timeIntervalSince1970: 105),
        latencyMilliseconds: 25,
        downloadMbps: 100,
        uploadMbps: 20,
        outcome: .success
    )
    let config = BenchmarkConfiguration(
        targetStrategy: .fixed(identifier: "t1"), sampleCount: 1, timeoutInterval: 30
    )
    let run = BenchmarkRun(
        exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
        configuration: config,
        samples: [sample],
        verificationState: .verified,
        createdAt: Date(timeIntervalSince1970: 100)
    )
    let aggregate = run.aggregate
    #expect(aggregate.sampleCount == 1)
    #expect(aggregate.successCount == 1)
    #expect(aggregate.averageLatencyMs == 25)
}

@Test
func benchmarkRunVerificationStateEquality() {
    #expect(BenchmarkRun.VerificationState.verified == .verified)
    #expect(BenchmarkRun.VerificationState.unverified(reason: "timeout") == .unverified(reason: "timeout"))
    #expect(BenchmarkRun.VerificationState.unverified(reason: "timeout") != .unverified(reason: "mismatch"))
    #expect(BenchmarkRun.VerificationState.unknown == .unknown)
}

@Test
func benchmarkRunUniqueId() {
    let startedAt = Date(timeIntervalSince1970: 1_717_171_700)
    let config = BenchmarkConfiguration(
        targetStrategy: .fixed(identifier: "t1"), sampleCount: 1, timeoutInterval: 30
    )
    let run1 = BenchmarkRun(
        exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
        configuration: config,
        samples: [],
        verificationState: .unknown,
        createdAt: startedAt
    )
    let run2 = BenchmarkRun(
        exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
        configuration: config,
        samples: [],
        verificationState: .unknown,
        createdAt: startedAt
    )
    #expect(run1.id != run2.id)
}

@Test
func benchmarkConfigurationFixedTargetStrategy() {
    let config = BenchmarkConfiguration(
        targetStrategy: .fixed(identifier: "benchmark.example.com"), sampleCount: 3, timeoutInterval: 30
    )
    if case let .fixed(id) = config.targetStrategy {
        #expect(id == "benchmark.example.com")
    } else {
        Issue.record("Expected fixed strategy")
    }
}

@Test
func benchmarkConfigurationDynamicTargetStrategy() {
    let config = BenchmarkConfiguration(targetStrategy: .dynamic, sampleCount: 3, timeoutInterval: 30)
    #expect(config.targetStrategy == .dynamic)
}

@Test
func benchmarkConfigurationCodableRoundTrip() throws {
    let config = BenchmarkConfiguration(
        targetStrategy: .fixed(identifier: "benchmark.example.com"),
        sampleCount: 5,
        timeoutInterval: 60,
        note: "test run"
    )
    let data = try JSONEncoder().encode(config)
    let decoded = try JSONDecoder().decode(BenchmarkConfiguration.self, from: data)
    #expect(decoded == config)
}

@Test
func benchmarkSampleOutcomeSuccess() {
    let sample = BenchmarkSample(
        exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
        targetIdentifier: "t1",
        startedAt: Date(timeIntervalSince1970: 100),
        endedAt: Date(timeIntervalSince1970: 110),
        latencyMilliseconds: 30,
        downloadMbps: 100,
        uploadMbps: 25,
        outcome: .success
    )
    #expect(sample.outcome == .success)
}

@Test
func benchmarkSampleOutcomeFailure() {
    let sample = BenchmarkSample(
        exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
        targetIdentifier: "t1",
        startedAt: Date(timeIntervalSince1970: 100),
        endedAt: Date(timeIntervalSince1970: 110),
        latencyMilliseconds: nil,
        downloadMbps: nil,
        uploadMbps: nil,
        outcome: .failure(reason: "timeout")
    )
    #expect(sample.outcome != .success)
}

@Test
func benchmarkSampleDuration() {
    let startedAt = Date(timeIntervalSince1970: 100)
    let endedAt = Date(timeIntervalSince1970: 130)
    let sample = BenchmarkSample(
        exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
        targetIdentifier: "t1",
        startedAt: startedAt,
        endedAt: endedAt,
        latencyMilliseconds: 30,
        downloadMbps: nil,
        uploadMbps: nil,
        outcome: .success
    )
    #expect(sample.duration == 30)
}

@Test
func benchmarkSampleCodableWithSuccess() throws {
    let sample = BenchmarkSample(
        exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
        targetIdentifier: "t1",
        startedAt: Date(timeIntervalSince1970: 100),
        endedAt: Date(timeIntervalSince1970: 110),
        latencyMilliseconds: 30,
        downloadMbps: 100,
        uploadMbps: 25,
        outcome: .success
    )
    let data = try JSONEncoder().encode(sample)
    let decoded = try JSONDecoder().decode(BenchmarkSample.self, from: data)
    #expect(decoded == sample)
}

@Test
func benchmarkSampleCodableWithFailure() throws {
    let sample = BenchmarkSample(
        exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
        targetIdentifier: "t1",
        startedAt: Date(timeIntervalSince1970: 100),
        endedAt: Date(timeIntervalSince1970: 110),
        latencyMilliseconds: nil,
        downloadMbps: nil,
        uploadMbps: nil,
        outcome: .failure(reason: "connection error")
    )
    let data = try JSONEncoder().encode(sample)
    let decoded = try JSONDecoder().decode(BenchmarkSample.self, from: data)
    #expect(decoded == sample)
    if case let .failure(reason) = decoded.outcome {
        #expect(reason == "connection error")
    } else {
        Issue.record("Expected failure outcome")
    }
}

@Test
func benchmarkSampleUniqueId() {
    let sample1 = BenchmarkSample(
        exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
        targetIdentifier: "t1",
        startedAt: Date(timeIntervalSince1970: 100),
        endedAt: Date(timeIntervalSince1970: 110),
        latencyMilliseconds: nil,
        downloadMbps: nil,
        uploadMbps: nil,
        outcome: .failure(reason: "e1")
    )
    let sample2 = BenchmarkSample(
        exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
        targetIdentifier: "t1",
        startedAt: Date(timeIntervalSince1970: 100),
        endedAt: Date(timeIntervalSince1970: 110),
        latencyMilliseconds: nil,
        downloadMbps: nil,
        uploadMbps: nil,
        outcome: .failure(reason: "e1")
    )
    #expect(sample1.id != sample2.id)
}
