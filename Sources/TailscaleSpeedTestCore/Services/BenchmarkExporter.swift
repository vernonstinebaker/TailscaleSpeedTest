import Foundation

public struct BenchmarkExporter: Sendable {
    public init() {}

    public func exportBatchCSV(_ batch: BenchmarkBatch) -> Data {
        var lines = ["Node,Download Mbps,Upload Mbps,Ping ms,Test Server,Date"]
        for run in batch.runs {
            let agg = run.aggregate
            let name = batch.displayName(for: run.exitNodeID)
            let dl = agg.averageDownloadMbps.map { String(format: "%.2f", $0) } ?? ""
            let ul = agg.averageUploadMbps.map { String(format: "%.2f", $0) } ?? ""
            let ping = agg.averageLatencyMs.map { String(format: "%.2f", $0) } ?? ""
            lines.append("\(name),\(dl),\(ul),\(ping),\(batch.testServer),\(batch.createdAt)")
        }
        return lines.joined(separator: "\n").data(using: .utf8) ?? Data()
    }

    public func exportSummaryCSV(_ aggregate: BenchmarkBatchAggregate) -> Data {
        var lines = ["Node,Avg Download Mbps,Download Range,Download CV %,Avg Upload Mbps,Avg Ping ms,Ping CV %"]
        for stats in aggregate.nodeStats {
            let name = stats.nodeID.rawValue
            let range = "\(Int(stats.minDownloadMbps))–\(Int(stats.maxDownloadMbps))"
            lines.append("\(name),\(String(format: "%.1f", stats.averageDownloadMbps)),\(range),\(String(format: "%.0f", stats.downloadCV)),\(String(format: "%.1f", stats.averageUploadMbps)),\(String(format: "%.0f", stats.averageLatencyMs)),\(String(format: "%.0f", stats.latencyCV))")
        }
        return lines.joined(separator: "\n").data(using: .utf8) ?? Data()
    }

    public func writeBatchCSV(_ batch: BenchmarkBatch) -> URL? {
        let data = exportBatchCSV(batch)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("benchmark-\(batch.id.uuidString.prefix(8)).csv")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    public func writeSummaryCSV(_ aggregate: BenchmarkBatchAggregate) -> URL? {
        let data = exportSummaryCSV(aggregate)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("summary-\(Int(Date().timeIntervalSince1970)).csv")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }
}
