import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@Test
func aggregateFromSingleSuccessfulSample() {
    let sample = BenchmarkSample(
        exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
        targetIdentifier: "t1",
        startedAt: Date(timeIntervalSince1970: 100),
        endedAt: Date(timeIntervalSince1970: 110),
        latencyMilliseconds: 50,
        downloadMbps: 100,
        uploadMbps: 25,
        outcome: .success
    )
    let agg = BenchmarkAggregate(samples: [sample])
    #expect(agg.sampleCount == 1)
    #expect(agg.successCount == 1)
    #expect(agg.failureCount == 0)
    #expect(agg.averageLatencyMs == 50)
    #expect(agg.medianLatencyMs == 50)
    #expect(agg.averageDownloadMbps == 100)
    #expect(agg.medianDownloadMbps == 100)
    #expect(agg.averageUploadMbps == 25)
    #expect(agg.medianUploadMbps == 25)
    #expect(agg.duration == 10)
}

@Test
func aggregateFromMultipleSuccessfulSamples() {
    let baseTime: TimeInterval = 100
    let measurements = [(1, 10, 20, 5), (2, 20, 40, 10), (3, 30, 60, 15), (4, 40, 80, 20), (5, 50, 100, 25)]
    let samples: [BenchmarkSample] = measurements.map { offset, latency, download, upload in
        BenchmarkSample(
            exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
            targetIdentifier: "t1",
            startedAt: Date(timeIntervalSince1970: baseTime + Double(offset)),
            endedAt: Date(timeIntervalSince1970: baseTime + Double(offset) + 2),
            latencyMilliseconds: Double(latency),
            downloadMbps: Double(download),
            uploadMbps: Double(upload),
            outcome: .success
        )
    }
    let agg = BenchmarkAggregate(samples: samples)
    #expect(agg.sampleCount == 5)
    #expect(agg.successCount == 5)
    #expect(agg.failureCount == 0)
    #expect(agg.averageLatencyMs == 30)
    #expect(agg.medianLatencyMs == 30)
    #expect(agg.averageDownloadMbps == 60)
    #expect(agg.medianDownloadMbps == 60)
    #expect(agg.averageUploadMbps == 15)
    #expect(agg.medianUploadMbps == 15)
}

@Test
func aggregateIgnoresFailedSamplesInMetrics() {
    let baseTime: TimeInterval = 100
    let success = BenchmarkSample(
        exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
        targetIdentifier: "t1",
        startedAt: Date(timeIntervalSince1970: baseTime),
        endedAt: Date(timeIntervalSince1970: baseTime + 5),
        latencyMilliseconds: 20,
        downloadMbps: 50,
        uploadMbps: 10,
        outcome: .success
    )
    let failure = BenchmarkSample(
        exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
        targetIdentifier: "t1",
        startedAt: Date(timeIntervalSince1970: baseTime + 10),
        endedAt: Date(timeIntervalSince1970: baseTime + 15),
        latencyMilliseconds: nil,
        downloadMbps: nil,
        uploadMbps: nil,
        outcome: .failure(reason: "timeout")
    )
    let agg = BenchmarkAggregate(samples: [success, failure])
    #expect(agg.sampleCount == 2)
    #expect(agg.successCount == 1)
    #expect(agg.failureCount == 1)
    #expect(agg.averageLatencyMs == 20)
    #expect(agg.medianLatencyMs == 20)
    #expect(agg.averageDownloadMbps == 50)
    #expect(agg.averageUploadMbps == 10)
}

@Test
func aggregateFromAllFailedSamples() {
    let baseTime: TimeInterval = 100
    let samples = [
        BenchmarkSample(
            exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
            targetIdentifier: "t1",
            startedAt: Date(timeIntervalSince1970: baseTime),
            endedAt: Date(timeIntervalSince1970: baseTime + 5),
            latencyMilliseconds: nil,
            downloadMbps: nil,
            uploadMbps: nil,
            outcome: .failure(reason: "timeout")
        ),
        BenchmarkSample(
            exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
            targetIdentifier: "t1",
            startedAt: Date(timeIntervalSince1970: baseTime + 10),
            endedAt: Date(timeIntervalSince1970: baseTime + 15),
            latencyMilliseconds: nil,
            downloadMbps: nil,
            uploadMbps: nil,
            outcome: .failure(reason: "connection lost")
        ),
    ]
    let agg = BenchmarkAggregate(samples: samples)
    #expect(agg.sampleCount == 2)
    #expect(agg.successCount == 0)
    #expect(agg.failureCount == 2)
    #expect(agg.averageLatencyMs == nil)
    #expect(agg.medianLatencyMs == nil)
    #expect(agg.averageDownloadMbps == nil)
    #expect(agg.medianDownloadMbps == nil)
    #expect(agg.averageUploadMbps == nil)
    #expect(agg.medianUploadMbps == nil)
}

@Test
func aggregateDurationFromEarliestToLatest() {
    let samples = [
        BenchmarkSample(
            exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
            targetIdentifier: "t1",
            startedAt: Date(timeIntervalSince1970: 100),
            endedAt: Date(timeIntervalSince1970: 105),
            latencyMilliseconds: 10,
            downloadMbps: 100,
            uploadMbps: 20,
            outcome: .success
        ),
        BenchmarkSample(
            exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
            targetIdentifier: "t1",
            startedAt: Date(timeIntervalSince1970: 106),
            endedAt: Date(timeIntervalSince1970: 120),
            latencyMilliseconds: 15,
            downloadMbps: 90,
            uploadMbps: 18,
            outcome: .success
        ),
    ]
    let agg = BenchmarkAggregate(samples: samples)
    #expect(agg.duration == 20)
}

@Test
func aggregateMedianWithEvenCount() {
    let baseTime: TimeInterval = 100
    func makeSample(latency: Double, offset: Double) -> BenchmarkSample {
        BenchmarkSample(
            exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
            targetIdentifier: "t1",
            startedAt: Date(timeIntervalSince1970: baseTime + offset),
            endedAt: Date(timeIntervalSince1970: baseTime + offset + 1),
            latencyMilliseconds: latency,
            downloadMbps: 100,
            uploadMbps: 10,
            outcome: .success
        )
    }
    let samples = [
        makeSample(latency: 10, offset: 0),
        makeSample(latency: 20, offset: 1),
        makeSample(latency: 30, offset: 2),
        makeSample(latency: 40, offset: 3),
    ]
    let agg = BenchmarkAggregate(samples: samples)
    #expect(agg.medianLatencyMs == 25)
}

@Test
func aggregateMedianWithOddCount() {
    let baseTime: TimeInterval = 100
    func makeSample(latency: Double, offset: Double) -> BenchmarkSample {
        BenchmarkSample(
            exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
            targetIdentifier: "t1",
            startedAt: Date(timeIntervalSince1970: baseTime + offset),
            endedAt: Date(timeIntervalSince1970: baseTime + offset + 1),
            latencyMilliseconds: latency,
            downloadMbps: 100,
            uploadMbps: 10,
            outcome: .success
        )
    }
    let samples = [
        makeSample(latency: 10, offset: 0),
        makeSample(latency: 30, offset: 1),
        makeSample(latency: 50, offset: 2),
    ]
    let agg = BenchmarkAggregate(samples: samples)
    #expect(agg.medianLatencyMs == 30)
}

@Test
func aggregateCodableRoundTrip() throws {
    let sample = BenchmarkSample(
        exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
        targetIdentifier: "t1",
        startedAt: Date(timeIntervalSince1970: 100),
        endedAt: Date(timeIntervalSince1970: 110),
        latencyMilliseconds: 50,
        downloadMbps: 100,
        uploadMbps: 25,
        outcome: .success
    )
    let agg = BenchmarkAggregate(samples: [sample])
    let data = try JSONEncoder().encode(agg)
    let decoded = try JSONDecoder().decode(BenchmarkAggregate.self, from: data)
    #expect(decoded == agg)
}

@Test
func aggregateEquality() {
    let sample = BenchmarkSample(
        exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
        targetIdentifier: "t1",
        startedAt: Date(timeIntervalSince1970: 100),
        endedAt: Date(timeIntervalSince1970: 110),
        latencyMilliseconds: 50,
        downloadMbps: 100,
        uploadMbps: 25,
        outcome: .success
    )
    let agg1 = BenchmarkAggregate(samples: [sample])
    let agg2 = BenchmarkAggregate(samples: [sample])
    #expect(agg1 == agg2)
}
