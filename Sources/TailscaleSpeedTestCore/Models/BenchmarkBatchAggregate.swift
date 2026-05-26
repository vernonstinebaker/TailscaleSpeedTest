import Foundation

public struct BenchmarkBatchAggregate: Sendable {
    public struct NodeStats: Sendable {
        public let nodeID: ExitNodeIdentifier
        public let averageDownloadMbps: Double
        public let minDownloadMbps: Double
        public let maxDownloadMbps: Double
        public let downloadCV: Double // coefficient of variation (%)
        public let averageUploadMbps: Double
        public let averageLatencyMs: Double
        public let latencyCV: Double // coefficient of variation (%)
        public let sampleCount: Int
        public let successCount: Int
    }

    public let nodeStats: [NodeStats]
    public let totalRuns: Int
    public let testServer: String
    public let createdAt: Date

    public init(batch: BenchmarkBatch) {
        self.nodeStats = batch.runs.map { run in
            let agg = run.aggregate
            let dlValues = run.samples.compactMap(\.downloadMbps)
            let latValues = run.samples.compactMap(\.latencyMilliseconds)

            let avgDL = agg.averageDownloadMbps ?? 0
            let minDL = dlValues.min() ?? 0
            let maxDL = dlValues.max() ?? 0
            let dlCV = avgDL > 0 ? (stdDev(dlValues) / avgDL) * 100 : 0

            let avgUL = agg.averageUploadMbps ?? 0
            let avgLat = agg.averageLatencyMs ?? 0
            let latCV = avgLat > 0 ? (stdDev(latValues) / avgLat) * 100 : 0

            return NodeStats(
                nodeID: run.exitNodeID,
                averageDownloadMbps: avgDL,
                minDownloadMbps: minDL,
                maxDownloadMbps: maxDL,
                downloadCV: dlCV,
                averageUploadMbps: avgUL,
                averageLatencyMs: avgLat,
                latencyCV: latCV,
                sampleCount: agg.sampleCount,
                successCount: agg.successCount
            )
        }
        self.totalRuns = batch.runs.count
        self.testServer = batch.testServer
        self.createdAt = batch.createdAt
    }

    public var stabilityRankings: [NodeStats] {
        nodeStats.sorted { $0.downloadCV < $1.downloadCV }
    }
}

private func stdDev(_ values: [Double]) -> Double {
    guard values.count > 1 else { return 0 }
    let mean = values.reduce(0, +) / Double(values.count)
    let variance = values.map { pow($0 - mean, 2) }.reduce(0, +) / Double(values.count - 1)
    return sqrt(variance)
}
