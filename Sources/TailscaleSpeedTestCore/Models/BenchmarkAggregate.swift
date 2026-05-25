import Foundation

public struct BenchmarkAggregate: Codable, Equatable, Hashable, Sendable {
    public var duration: TimeInterval
    public var sampleCount: Int
    public var successCount: Int
    public var failureCount: Int
    public var averageLatencyMs: Double?
    public var medianLatencyMs: Double?
    public var averageDownloadMbps: Double?
    public var medianDownloadMbps: Double?
    public var averageUploadMbps: Double?
    public var medianUploadMbps: Double?

    public init(samples: [BenchmarkSample]) {
        sampleCount = samples.count
        let successful = samples.filter { $0.outcome == .success }
        successCount = successful.count
        failureCount = sampleCount - successCount

        if let start = samples.map(\.startedAt).min(),
           let end = samples.map(\.endedAt).max()
        {
            duration = end.timeIntervalSince(start)
        } else {
            duration = 0
        }

        let latencies = successful.compactMap(\.latencyMilliseconds)
        averageLatencyMs = latencies.average
        medianLatencyMs = latencies.median

        let downloads = successful.compactMap(\.downloadMbps)
        averageDownloadMbps = downloads.average
        medianDownloadMbps = downloads.median

        let uploads = successful.compactMap(\.uploadMbps)
        averageUploadMbps = uploads.average
        medianUploadMbps = uploads.median
    }
}

private extension Collection where Element == Double {
    var average: Double? {
        guard !isEmpty else { return nil }
        return reduce(0, +) / Double(count)
    }

    var median: Double? {
        guard !isEmpty else { return nil }
        let sorted = sorted()
        let mid = sorted.count / 2
        if sorted.count.isMultiple(of: 2) {
            return (sorted[mid - 1] + sorted[mid]) / 2
        }
        return sorted[mid]
    }
}
