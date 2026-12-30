import Foundation
import OSLog

public struct BenchmarkExporter: Sendable {
    private static let logger = Logger(subsystem: "plus.agility.TailscaleSpeedTest", category: "exporter")

    public init() {}

    public func exportBatchCSV(_ batch: BenchmarkBatch) -> String {
        var lines = ["Node,Download Mbps,Upload Mbps,Ping ms,Test Server,Date"]
        let timestamp = batch.createdAt.ISO8601Format()
        for run in batch.runs {
            let agg = run.aggregate
            let name = Self.csvField(batch.displayName(for: run.exitNodeID))
            let download = agg.averageDownloadMbps.map { String(format: "%.2f", $0) } ?? ""
            let upload = agg.averageUploadMbps.map { String(format: "%.2f", $0) } ?? ""
            let ping = agg.averageLatencyMs.map { String(format: "%.2f", $0) } ?? ""
            let server = Self.csvField(batch.testServer)
            lines.append("\(name),\(download),\(upload),\(ping),\(server),\(timestamp)")
        }
        return lines.joined(separator: "\n")
    }

    public func exportSummaryCSV(_ aggregate: BenchmarkBatchAggregate, nodeNames: [String: String] = [:]) -> String {
        var lines = ["Node,Avg Download Mbps,Download Range,Download CV %,Avg Upload Mbps,Avg Ping ms,Ping CV %"]
        for stats in aggregate.nodeStats {
            let name = Self.csvField(nodeNames[stats.nodeID.rawValue] ?? stats.nodeID.rawValue)
            let range = "\(Int(stats.minDownloadMbps))–\(Int(stats.maxDownloadMbps))"
            let avgDownload = String(format: "%.1f", stats.averageDownloadMbps)
            let downloadCV = String(format: "%.0f", stats.downloadCV)
            let avgUpload = String(format: "%.1f", stats.averageUploadMbps)
            let avgPing = String(format: "%.0f", stats.averageLatencyMs)
            let pingCV = String(format: "%.0f", stats.latencyCV)
            lines.append("\(name),\(avgDownload),\(range),\(downloadCV),\(avgUpload),\(avgPing),\(pingCV)")
        }
        return lines.joined(separator: "\n")
    }

    public func writeBatchCSV(_ batch: BenchmarkBatch) -> URL? {
        let content = exportBatchCSV(batch)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("benchmark-\(batch.id.uuidString.prefix(8)).csv")
        do {
            try content.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            Self.logger.error("Failed to write batch CSV: \(error.localizedDescription)")
            return nil
        }
    }

    public func writeSummaryCSV(_ aggregate: BenchmarkBatchAggregate, nodeNames: [String: String] = [:]) -> URL? {
        let content = exportSummaryCSV(aggregate, nodeNames: nodeNames)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("summary-\(Int(Date().timeIntervalSince1970)).csv")
        do {
            try content.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            Self.logger.error("Failed to write summary CSV: \(error.localizedDescription)")
            return nil
        }
    }

    /// Escapes a field per RFC 4180 when it contains commas, quotes, or line breaks.
    static func csvField(_ raw: String) -> String {
        guard raw.contains(",") || raw.contains("\"") || raw.contains("\n") || raw.contains("\r") else {
            return raw
        }
        let escaped = raw.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
    }
}
